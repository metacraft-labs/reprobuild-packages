## `npm_tree_package(...)` -- the from-source build of an npm command-line
## package, installed as `npm install --global` lays a package out.
##
## reprobuild's `node_package` builds a package that its upstream bundles: it
## runs the bundle script and installs the directory that holds the bundle's
## entry file, which is everything a bundle needs. A package that is not
## bundled (eslint, svgo, http-server) loads its own modules and its
## dependencies from `node_modules` when it runs, so that one directory does
## not run on its own. This helper is the same pipeline with a different
## delivery, and it also serves a package whose build script writes its
## release to a directory beside other files the package ships
## (npm-check-updates: `build/`, plus `package.json`), with launchers for
## every command of its `bin` field:
##
## 1. **Fetch** the source named by the recipe's `fetch:` block: a release
##    archive, or a commit as `git archive` output. The action has the id and
##    the outputs `node_package`'s fetch has, so it coalesces with the
##    `from-source-npm` convention's own fetch.
## 2. **Vendor** the committed `npm-build-closure.manifest` into a private npm
##    cache (`repro_project_dsl/npm_vendor`).
## 3. **Build** in a canonical work tree. The committed
##    `npm-build-closure.package-lock.json` replaces any lock the archive
##    carries, and `npm ci --omit=dev --ignore-scripts` installs the
##    production closure from the private cache alone
##    (`npm_config_offline=true`). The manifest names exactly that closure, so
##    a dependency it missed fails with `ENOTCACHED` instead of being fetched.
##    Install scripts are not run: each recipe's test checks that no
##    production member of its lock declares one, and the root's own
##    lifecycle scripts (`prepare` and the like) drive development tools that
##    a production install does not have. (With a `buildScript`, the install
##    includes the development closure, and `npm run <buildScript>` follows;
##    see `npm_tree_package`.) Then two kinds of symbolic link are
##    removed from the tree's `node_modules`: a link back to the project
##    itself, which npm creates when the project depends on itself (ESLint's
##    development dependency `"eslint": "file:."` makes `node_modules/eslint`
##    a link to `..`), and a link whose target does not exist (a development
##    workspace the release archive does not carry, or a `.bin` link into the
##    removed self-link). The install below puts the project where such a
##    self-reference finds it anyway.
## 4. **Install** the whole tree -- the package's files, its `package.json`
##    and the production `node_modules` -- under `usr/lib/node_modules/<name>/`,
##    the layout `npm install --global` gives a package (and nixpkgs'
##    `buildNpmPackage` its output), so a dependency that requires the
##    package by name resolves it through the enclosing `node_modules`. One
##    launcher pair per command goes to `usr/bin/<command>` (and `.cmd` for
##    Windows). Each launcher runs `node` on the command's script by a path
##    relative to itself, as `node_package`'s launchers do, so the prefix stays
##    relocatable; `node` comes from `PATH`. A recipe can leave out of the
##    tree what its release archive carries prebuilt (`withoutPaths`), keep
##    only what `npm pack` would ship once its build script has run
##    (`delivered`), and have the package's man pages installed where
##    `npm install --global` links them (`manPages`).
##
## The result is a `NodePackageResult`, so a recipe slices its commands with
## the stdlib's `executable`, exactly as a `node_package` recipe does.

import std/[options, os, strutils]

import repro_project_dsl
import repro_project_dsl/npm_vendor

import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/types/package_result

type
  NpmTreeCommand* = tuple[name, script: string]
    ## A command the package's `bin` field declares: the name installed at
    ## `usr/bin/<name>`, and its script relative to the package root.

const
  NpmTreeCiArgs* = ["--no-progress", "--omit=dev", "--ignore-scripts"]
    ## The arguments of the build's `npm ci`.
  NpmTreeBuildCiArgs* = ["--no-progress", "--ignore-scripts"]
    ## The arguments of the build's `npm ci` when it runs a build script,
    ## which needs the development dependencies.
  NpmTreeFetchScratchSubdir = ".repro/fetch"
    ## Where the source archive and its stamp land: the value
    ## `node_package` and the `from-source-npm` convention use, so the
    ## three fetches of one archive are one action.
  DeliveredPathRewriter = """
const fs = require("fs"), path = require("path");
const work = process.argv[1], dist = process.argv[2];
const spellings = [...new Set([work, work.replace(/\\/g, "/"),
  work.replace(/\//g, "\\")])].sort((a, b) => b.length - a.length);
const walk = (dir) => {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) { walk(p); continue; }
    if (!e.isFile() || !/\.(m?js|cjs|map)$/.test(e.name)) continue;
    const before = fs.readFileSync(p, "latin1");
    let after = before;
    for (const s of spellings) after = after.split(s).join(".");
    if (after !== before) fs.writeFileSync(p, after, "latin1");
  }
};
walk(dist);
"""
    ## Rewrites the work tree's absolute path, in either slash spelling, to
    ## `.` in the delivered tree, as `node_package` does for a bundle. An
    ## unbundled tree is not expected to name it at all; this keeps a module
    ## that records its own path from carrying the build host's into the
    ## installed prefix. Single-quoted on the shell line, so it must not
    ## contain a single quote. Symbolic links (`node_modules/.bin`) are not
    ## followed.
  LinkPruner = """
const fs = require("fs"), path = require("path");
const root = fs.realpathSync(process.argv[1]);
const remove = (p) => { try { fs.unlinkSync(p); } catch { fs.rmdirSync(p); } };
const pass = (dir, doomed) => {
  let entries = [];
  try { entries = fs.readdirSync(dir, { withFileTypes: true }); }
  catch { return; }
  for (const e of entries) {
    const p = path.join(dir, e.name);
    if (e.isSymbolicLink()) {
      let target = null;
      try { target = fs.realpathSync(p); } catch {}
      if (doomed(target)) remove(p);
    } else if (e.isDirectory()) {
      pass(p, doomed);
    }
  }
};
const modules = path.join(root, "node_modules");
pass(modules, (target) => target === root);
pass(modules, (target) => target === null);
"""
    ## Removes, under the work tree's `node_modules`, every symbolic link
    ## that resolves to the work tree itself, then every link that resolves
    ## to nothing (the first pass can leave `.bin` links dangling). The same
    ## clean-up nixpkgs' ESLint and svgo builds do by hand. Single-quoted on
    ## the shell line, so it must not contain a single quote.

proc q(value: string): string =
  value.replace("\\", "/").replace("\"", "\\\"")

proc npmTreeFetchActionId*(packageName: string): string =
  ## The fetch's action id: the one `node_package` gives the same fetch.
  var sanitized = ""
  for ch in packageName:
    if ch in {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '-', '_', '.'}:
      sanitized.add(ch)
    else:
      sanitized.add('_')
  if sanitized.len == 0:
    sanitized = "x"
  "npm-fetch-" & sanitized

proc npmTreeBuildActionId*(packageName: string): string =
  "npm-tree-build-" & packageName

proc npmTreeInstallActionId*(packageName: string): string =
  "npm-tree-install-" & packageName

proc normalizedScript(script: string): string =
  ## `./bin/x` and `bin/x` name the same script; launchers use the latter.
  result = script.replace("\\", "/")
  while result.startsWith("./"):
    result = result[2 .. ^1]

proc emitFetchAction(packageName, projectRoot, extractedRel: string):
    Option[BuildActionDef] =
  ## The source fetch, when the recipe declared one: download, verify against
  ## the pinned digest, extract into a staging directory and move it into
  ## place. The same program `node_package` emits.
  if packageName.len == 0 or projectRoot.len == 0:
    return none(BuildActionDef)
  let spec = registeredFetchSpec(packageName)
  if spec.url.len == 0 or spec.hashHex.len == 0:
    return none(BuildActionDef)
  let scratch = projectRoot / NpmTreeFetchScratchSubdir
  createDir(scratch)
  let stamp = scratch / (spec.hashHex & ".stamp")
  let tarball = scratch / (spec.hashHex & ".tar")
  let extracted = projectRoot / extractedRel
  createDir(parentDir(extracted))
  var resolvedUrl = spec.url
  if resolvedUrl.startsWith("file:./") or resolvedUrl.startsWith("file:../"):
    resolvedUrl = "file://" &
      (projectRoot / resolvedUrl[5 .. ^1]).replace("\\", "/")
  var fetchToolRefs = shellFetchToolIdentityRefs(
    @[sourceFetchHashTool(spec.hashAlg)],
    copiesDataFile = spec.kind == dfkDataFile,
    archiveUrl = resolvedUrl)
  let staged = extracted & ".repro-extract-" & spec.hashHex
  var script = "set -e; "
  script.add("rm -rf \"" & q(staged) & "\"; ")
  script.add("mkdir -p \"" & q(staged) & "\"; ")
  case spec.kind
  of dfkGitArchive:
    # A tagged commit, acquired as `git archive` output, exactly as the
    # convention's own fetch acquires it (with the same tools); the digest
    # below pins that tar.
    fetchToolRefs.add("git")
    fetchToolRefs.add("ssh")
    script.add(gitArchiveFetchScript(q(resolvedUrl), q(spec.gitRevision),
      q(tarball)))
  of dfkTarball, dfkDataFile:
    script.appendCurlDownload(tarball, resolvedUrl)
  case spec.hashAlg
  of dshaSha256:
    script.add("echo \"" & q(spec.hashHex) & "  " & q(tarball) &
      "\" | sha256sum -c -; ")
  of dshaBlake3:
    script.add("echo \"" & q(spec.hashHex) & "  " & q(tarball) &
      "\" | b3sum -c -; ")
  script.appendTarExtraction(tarball, staged, spec.extractStrip)
  script.add("rm -rf \"" & q(extracted) & "\"; ")
  script.add("mv \"" & q(staged) & "\" \"" & q(extracted) & "\"; ")
  script.appendVerifiedFetchStamp(stamp)
  some(buildAction(
    id = npmTreeFetchActionId(packageName),
    call = inlineExecCall(@["sh", "-c", script], projectRoot),
    inputs = @[],
    outputs = @[stamp],
    # The extracted tree is fixed by the digest the program verifies: a
    # fixed-output action, which the portable lookup resolves without the
    # network.
    declaredOutputs = @[extracted],
    fixedOutput = true,
    pool = "fetch",
    cacheable = false,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = "npm_tree_package.fetch",
    env = shellFetchRuntimeEnv(),
    toolIdentityRefs = fetchToolRefs))

proc npm_tree_package*(commands: openArray[NpmTreeCommand];
                       name = "";
                       srcDir = "src";
                       destdir = "";
                       withoutPaths: openArray[string] = [];
                       manPages: openArray[string] = [];
                       buildScript = "";
                       delivered: openArray[string] = [];
                       extraEnv: seq[(string, string)] = @[]):
    NodePackageResult =
  ## Fetch -> vendor into a private npm cache -> offline
  ## `npm ci --omit=dev --ignore-scripts` -> install the whole tree and a
  ## launcher pair per command.
  ##
  ## `commands` lists the package's `bin` entries; at least one. `name` is
  ## the package's directory under `usr/lib/node_modules/` -- its npm name --
  ## and defaults to the first command's name. `withoutPaths` are paths,
  ## relative to the package root, left out of the installed tree: files the
  ## release archive carries prebuilt that this build does not produce.
  ## `manPages` are the package's `man` entries, relative to its root; each
  ## is also installed at `usr/share/man/man<section>/`, where
  ## `npm install --global` links it, the section being the file's
  ## extension.
  ##
  ## `buildScript` names a `package.json` script to run after the install,
  ## for a package whose release is built from its source (bundled, or
  ## compiled to JavaScript). The install then includes the development
  ## dependencies the script needs (`npm ci` without `--omit=dev`), so the
  ## work tree holds the whole development closure, and `delivered` must
  ## list what the installed tree keeps instead: what `npm pack` would ship,
  ## the package's `files` and its `package.json`.
  requireCrossTargetConsulted("npm_tree_package")
  doAssert commands.len > 0, "npm_tree_package needs at least one command"
  doAssert buildScript.len == 0 or delivered.len > 0,
    "a build script installs the development closure; list what to deliver"
  for path in @withoutPaths & @delivered:
    doAssert path.len > 0 and not path.isAbsolute and ".." notin path and
      "\"" notin path, "not a path inside the package: " & path
  let pkgName = currentOwningPackage()
  let projectRoot = activeProviderProjectRoot()
  let libName = if name.len > 0: name else: commands[0].name

  let extractedRel = block:
    let raw = registeredFetchSpec(pkgName).extractedRoot
    if raw.len > 0: raw
    elif srcDir.len > 0: srcDir
    else: "src"

  let fetchOpt = emitFetchAction(pkgName, projectRoot, extractedRel)
  var vendorEdge = BuildActionDef()
  if projectRoot.len > 0:
    vendorEdge = emitNpmVendorAction(projectRoot, pkgName,
      (if fetchOpt.isSome: fetchOpt.get().id else: ""),
      (if fetchOpt.isSome and fetchOpt.get().outputs.len > 0:
         fetchOpt.get().outputs[0]
       else: ""))

  let underProject = proc (rel: string): string =
    if projectRoot.len > 0: projectRoot / rel else: rel
  let effectiveDestdir =
    if destdir.len > 0: destdir
    else: underProject(".repro/build/node/out")
  # The canonical work tree: every checkout of the recipe builds at the same
  # path, as `node_package`'s does (its comment has the measurements).
  let canonicalKey =
    if projectRoot.len > 0 and pkgName.len > 0:
      canonicalWorkKeyFor("node-build", pkgName, logicalRecipePath(projectRoot))
    else: ""
  let scratchDir = underProject(".repro/build/node-work")
  let workRoot =
    if canonicalKey.len > 0: "$" & CanonicalWorkDirVar
    else: q(scratchDir)
  let workTree = workRoot & "/src"
  let distDir = underProject(".repro/build/node/dist")

  var extraEnvPrefix = ""
  for (k, v) in extraEnv:
    extraEnvPrefix.add(k & "=\"" & q(v) & "\" ")
  var buildProgram = "set -e; "
  if canonicalKey.len > 0:
    buildProgram.add(": \"${" & CanonicalWorkDirVar & ":?the engine gives " &
      "this edge a canonical work tree}\"; ")
  buildProgram.add("mkdir -p \"" & workTree & "\"; " &
    "cp -R \"" & q(extractedRel) & "/.\" \"" & workTree & "/\"; ")
  let overrideLock =
    if projectRoot.len > 0: npmBuildClosureLockPath(projectRoot) else: ""
  let hasOverrideLock = overrideLock.len > 0 and fileExists(overrideLock)
  if hasOverrideLock:
    buildProgram.add("cp -f \"" & q(overrideLock) & "\" \"" &
      workTree & "/package-lock.json\"; ")
  buildProgram.add("cd \"" & workTree & "\"; ")
  if projectRoot.len > 0:
    buildProgram.add("export npm_config_cache=\"" &
      q(npmPrivateCacheDir(projectRoot)) & "\"; ")
  buildProgram.add("export npm_config_offline=true npm_config_audit=false " &
    "npm_config_fund=false npm_config_update_notifier=false " &
    "npm_config_logs_max=0; ")
  # The host-state isolation `node_package` applies, for the same reasons:
  # npm's user and global configuration, git's configuration and repository
  # discovery, OpenSSL's system configuration, the home directory and node's
  # compile cache all live in the work tree instead.
  if projectRoot.len > 0:
    let hermetic = workRoot & "/hermetic"
    let ceiling = if canonicalKey.len > 0: workRoot else: q(projectRoot)
    buildProgram.add("mkdir -p \"" & hermetic & "/home\"; ")
    buildProgram.add("export HOME=\"" & hermetic & "/home" &
      "\" USERPROFILE=\"" & hermetic & "/home" &
      "\" NODE_DISABLE_COMPILE_CACHE=1; ")
    buildProgram.add(": > \"" & hermetic & "/openssl.cnf\"; ")
    buildProgram.add("export npm_config_userconfig=\"" &
      hermetic & "/npmrc\" npm_config_globalconfig=\"" &
      hermetic & "/global-npmrc\" GIT_CONFIG_NOSYSTEM=1 " &
      "GIT_CONFIG_GLOBAL=\"" & hermetic & "/gitconfig\" " &
      "GIT_CEILING_DIRECTORIES=\"" & ceiling & "\" " &
      "OPENSSL_CONF=\"" & hermetic & "/openssl.cnf\"; ")
  let ciArgs =
    if buildScript.len > 0: @NpmTreeBuildCiArgs else: @NpmTreeCiArgs
  buildProgram.add(extraEnvPrefix & "npm ci " & ciArgs.join(" ") & "; ")
  buildProgram.add("node -e '" & LinkPruner & "' \"" & workTree & "\"; ")
  if buildScript.len > 0:
    buildProgram.add(extraEnvPrefix & "npm run " & buildScript & "; ")
  # The installed package carries the lock npm recorded inside
  # `node_modules` (`.package-lock.json`), not the build's input lock, as an
  # `npm install` of the published package would.
  buildProgram.add("rm -f package-lock.json; ")
  for path in withoutPaths:
    buildProgram.add("rm -rf \"" & q(path) & "\"; ")
  buildProgram.add("rm -rf \"" & q(distDir) & "\"; ")
  buildProgram.add("mkdir -p \"" & q(distDir) & "\"; ")
  if delivered.len > 0:
    for path in delivered:
      let rel = normalizedScript(path)
      let parent = rel.parentDir
      if parent.len > 0:
        buildProgram.add("mkdir -p \"" & q(distDir) & "/" & q(parent) &
          "\"; ")
      buildProgram.add("cp -R \"" & workTree & "/" & q(rel) & "\" \"" &
        q(distDir) & "/" & q(rel) & "\"; ")
  else:
    buildProgram.add("cp -R \"" & workTree & "/.\" \"" & q(distDir) & "/\"; ")
  buildProgram.add("node -e '" & DeliveredPathRewriter & "' \"" &
    workTree & "\" \"" & q(distDir) & "\"")
  let compileEdge = buildAction(
    id = npmTreeBuildActionId(pkgName),
    call = inlineExecCall(@["sh", "-c", buildProgram], projectRoot),
    deps = (if vendorEdge.id.len > 0: @[vendorEdge.id] else: @[]),
    inputs = (if vendorEdge.outputs.len > 0: @[vendorEdge.outputs[0]]
              else: @[]) &
             (if hasOverrideLock: @[overrideLock] else: @[]),
    outputs = @[],
    declaredOutputs = @[distDir],
    scratchDirs = (if canonicalKey.len > 0: @[] else: @[scratchDir]),
    canonicalWorkKey = canonicalKey,
    pool = "compile",
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = "npm_tree_package.build",
    # Every command the program runs: a path-provisioned build puts only
    # the declared tools on the action's PATH.
    toolIdentityRefs = @["sh", "npm", "node", "mkdir", "cp", "rm"])

  let usr = effectiveDestdir / "usr"
  let libDir = usr / "lib" / "node_modules" / libName
  let binDir = usr / "bin"
  var installScript = "set -e; "
  installScript.add("rm -rf \"" & q(libDir) & "\"; ")
  installScript.add("mkdir -p \"" & q(libDir) & "\" \"" & q(binDir) & "\"; ")
  installScript.add("cp -R \"" & q(distDir) & "/.\" \"" & q(libDir) & "/\"; ")
  for page in manPages:
    let rel = normalizedScript(page)
    let section = splitFile(rel).ext.strip(chars = {'.'})
    doAssert section.len > 0 and rel notin withoutPaths,
      "not a man page of the installed tree: " & page
    let manDir = usr / "share" / "man" / ("man" & section)
    installScript.add("mkdir -p \"" & q(manDir) & "\"; ")
    installScript.add("cp \"" & q(distDir) & "/" & q(rel) & "\" \"" &
      q(manDir) & "/\"; ")
  for command in commands:
    let script = normalizedScript(command.script)
    installScript.add("printf '%s\\n' " &
      "'#!/usr/bin/env bash' " &
      "'d=\"$(cd \"$(dirname \"$0\")\" && pwd)\"' " &
      "'exec node \"$d/../lib/node_modules/" & libName & "/" & script &
        "\" \"$@\"' > \"" &
      q(binDir) & "/" & command.name & "\"; ")
    installScript.add("chmod +x \"" & q(binDir) & "/" & command.name & "\"; ")
    installScript.add("printf '%s\\r\\n' " &
      "'@echo off' " &
      "'node \"%~dp0\\..\\lib\\node_modules\\" & libName & "\\" &
        script.replace("/", "\\") & "\" %*' > \"" &
      q(binDir) & "/" & command.name & ".cmd\"; ")
  let installEdge = buildAction(
    id = npmTreeInstallActionId(pkgName),
    call = inlineExecCall(@["sh", "-c", installScript], projectRoot),
    deps = @[compileEdge.id],
    inputs = @[],
    outputs = @[effectiveDestdir],
    pool = "compile",
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = "npm_tree_package.install",
    toolIdentityRefs = @["sh", "rm", "mkdir", "cp", "printf", "chmod"])

  NodePackageResult(
    compileEdge: compileEdge,
    installEdge: installEdge,
    destdir: effectiveDestdir,
    components: standardComponents())
