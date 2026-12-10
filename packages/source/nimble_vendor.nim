## Pinned git sources for the catalog's Nim applications, and the nimble
## dependency closure each of them commits beside its recipe.
##
## A Nim application's `.nimble` file names its dependencies by package
## name and version range, and `nimble install` resolves them against the
## package index and clones them while it builds. A recipe here pins that
## resolution instead. `nimble-vendor.manifest` beside the recipe names
## every package of the closure by git URL, commit and SHA-256; each one is
## fetched by its own edge, and the compile puts each on the search path
## with `--noNimblePath`, so nothing outside the manifest can satisfy an
## import. That is how Nixpkgs' `buildNimPackage` builds the same programs:
## one `--path` per entry of the package's `lock.json`, no nimble at build
## time.
##
## Every source, the application's own included, is a `git archive
## --format=tar` of a commit, verified against the SHA-256 the manifest or
## the recipe records before it is unpacked: the same acquisition as a
## recipe's `fetch:` block with `gitUrl:` (`repro_project_dsl/shell_fetch`).
## The archive's bytes come from git's tar writer as well as from the tree,
## so each pin is also checked against the commit's tree id when it is
## taken.
##
## The manifest is plain text, one package per line, six tab-separated
## fields:
##
##   name  git-url  version  commit  sha256  srcDir
##
## `version` is the tag the commit carries (`#<commit>` for an untagged
## pin), `srcDir` the directory inside the tree that holds the package's
## modules (`.` for the root). Lines starting with `#` are comments; the
## first must be `NimbleVendorManifestHeader`.

import std/[os, sequtils, strutils]

import repro_project_dsl
import repro_project_dsl/shell_fetch
import repro_dsl_stdlib/active_context
import repro_dsl_stdlib/operations/zig_c
import repro_dsl_stdlib/types/package_result

const
  NimbleVendorManifestHeader* = "# repro nimble vendor manifest v1"
  NimbleVendorManifestName* = "nimble-vendor.manifest"
    ## The closure's file, beside the recipe's `repro.nim`.
  NimbleFetchScratchSubdir* = ".repro/fetch"
    ## Where the verified archives are kept, as for every source fetch.
  NimbleSourcesSubdir* = ".repro/nimble-sources"
    ## Where each source is unpacked, one directory per package name.

type
  NimbleSource* = object
    name*: string     ## the nimble package name (an id part and directory)
    url*: string      ## the https git remote
    version*: string  ## the tag the commit carries, or `#<commit>`
    commit*: string   ## 40 lower-case hex digits
    sha256*: string   ## of `git archive --format=tar <commit>`
    srcDir*: string   ## the modules' directory inside the tree (`.` = root)

proc isLowerHex(value: string; digits: int): bool =
  value.len == digits and value.allCharsInSet({'0' .. '9', 'a' .. 'f'})

proc validateNimbleSource*(s: NimbleSource) =
  ## Refuse a pin that could not be verified, or a path that would leave
  ## the package's own tree.
  if s.name.len == 0 or
      not s.name.allCharsInSet({'A' .. 'Z', 'a' .. 'z', '0' .. '9', '_', '-',
                                '.'}) or s.name in [".", ".."]:
    raise newException(ValueError, "nimble source: bad name '" & s.name & "'")
  if not s.url.startsWith("https://") or
      s.url.contains({' ', '\t', '"', '\'', '\\', '$', '`'}):
    raise newException(ValueError, "nimble source '" & s.name &
      "': the git URL must be a plain https URL, got '" & s.url & "'")
  if s.version.len == 0:
    raise newException(ValueError, "nimble source '" & s.name &
      "': an empty version")
  if not isLowerHex(s.commit, 40):
    raise newException(ValueError, "nimble source '" & s.name &
      "': the commit must be 40 lower-case hex digits, got '" & s.commit & "'")
  if not isLowerHex(s.sha256, 64):
    raise newException(ValueError, "nimble source '" & s.name &
      "': the sha256 must be 64 lower-case hex digits, got '" & s.sha256 & "'")
  if s.srcDir.len == 0 or s.srcDir.isAbsolute or
      ".." in s.srcDir.split('/') or
      s.srcDir.contains({' ', '\t', '"', '\'', '\\', '$', '`'}):
    raise newException(ValueError, "nimble source '" & s.name &
      "': bad srcDir '" & s.srcDir & "'")

proc parseNimbleVendorManifest*(text: string): seq[NimbleSource] =
  ## The closure a manifest pins, in file order. Raises on a malformed line,
  ## a package listed twice or a missing header.
  var sawHeader = false
  for raw in text.splitLines:
    let line = raw.strip(leading = false)
    if line.len == 0:
      continue
    if line.startsWith("#"):
      if not sawHeader and line != NimbleVendorManifestHeader:
        raise newException(ValueError, "nimble vendor manifest: the first " &
          "line must be '" & NimbleVendorManifestHeader & "'")
      sawHeader = true
      continue
    if not sawHeader:
      raise newException(ValueError, "nimble vendor manifest: missing the '" &
        NimbleVendorManifestHeader & "' header")
    let fields = line.split('\t')
    if fields.len != 6:
      raise newException(ValueError, "nimble vendor manifest: expected 6 " &
        "tab-separated fields, got " & $fields.len & ": " & line)
    let s = NimbleSource(name: fields[0], url: fields[1], version: fields[2],
      commit: fields[3], sha256: fields[4], srcDir: fields[5])
    validateNimbleSource(s)
    for existing in result:
      if existing.name == s.name:
        raise newException(ValueError, "nimble vendor manifest: '" & s.name &
          "' is listed twice")
    result.add(s)
  if not sawHeader:
    raise newException(ValueError, "nimble vendor manifest: missing the '" &
      NimbleVendorManifestHeader & "' header")

proc readNimbleVendorManifest*(recipeRoot: string): seq[NimbleSource] =
  ## The closure committed beside the recipe at `recipeRoot`. Read when the
  ## graph is emitted, so every pin reaches its fetch edge's fingerprint.
  let path = recipeRoot / NimbleVendorManifestName
  if not fileExists(path):
    raise newException(IOError, "nimble vendor manifest: " & path &
      " is missing; a Nim recipe builds only from a pinned closure")
  parseNimbleVendorManifest(readFile(path))

proc nimbleSourceDir*(projectRoot: string; s: NimbleSource): string =
  ## Where `s` is unpacked.
  projectRoot / NimbleSourcesSubdir / s.name

proc nimbleSearchPath*(projectRoot: string; s: NimbleSource): string =
  ## The directory `--path:` names for `s`: its tree, or its `srcDir`.
  if s.srcDir == ".": nimbleSourceDir(projectRoot, s)
  else: nimbleSourceDir(projectRoot, s) / s.srcDir

proc nimbleSourceFetchId*(packageName: string; s: NimbleSource): string =
  ## `nimble-fetch-<package>-<source>`, with every byte outside
  ## `[A-Za-z0-9._-]` an underscore.
  result = "nimble-fetch-"
  for ch in packageName & "-" & s.name:
    result.add(if ch.isAlphaNumeric or ch in {'-', '_', '.'}: ch else: '_')

proc nimbleSourceStamp*(projectRoot: string; s: NimbleSource): string =
  ## The fetch edge's output: written once the archive is verified and
  ## unpacked.
  projectRoot / NimbleFetchScratchSubdir / (s.sha256 & ".stamp")

proc nimbleSourceFetchScript*(projectRoot: string; s: NimbleSource): string =
  ## The fetch edge's shell program: fetch exactly the pinned commit,
  ## `git archive` it, refuse the archive unless it hashes to the pin, then
  ## unpack it beside its final place and move it there. Exposed for the
  ## tests.
  validateNimbleSource(s)
  proc dq(value: string): string =
    value.replace("\\", "/").replace("\"", "\\\"")
  let scratch = projectRoot / NimbleFetchScratchSubdir
  let tarball = scratch / (s.sha256 & ".tar")
  let extracted = nimbleSourceDir(projectRoot, s)
  let staged = extracted & ".repro-extract-" & s.sha256
  result = "set -e; "
  result.add("mkdir -p \"" & dq(scratch) & "\" \"" & dq(extracted.parentDir) &
    "\"; ")
  result.add("rm -rf \"" & dq(staged) & "\"; mkdir -p \"" & dq(staged) &
    "\"; ")
  result.add(gitArchiveFetchScript(dq(s.url), s.commit, dq(tarball)))
  result.add("rm -rf \"" & dq(tarball) & ".git\"; ")
  result.add("echo \"" & s.sha256 & "  " & dq(tarball) &
    "\" | sha256sum -c -; ")
  # `git archive` writes the tree at the archive's root: nothing to strip.
  result.appendTarExtraction(tarball, staged, 0)
  result.add("rm -rf \"" & dq(extracted) & "\"; ")
  result.add("mv \"" & dq(staged) & "\" \"" & dq(extracted) & "\"; ")
  result.appendVerifiedFetchStamp(nimbleSourceStamp(projectRoot, s))

const NimbleFetchTools* = ["sh", "rm", "mkdir", "mv", "git", "sha256sum",
                           "tar"]
  ## What a fetch edge runs, so the recipe declares each as a build tool.

proc emitNimbleSourceFetch*(projectRoot, packageName: string;
                            s: NimbleSource): BuildActionDef =
  ## The fetch edge for `s`. One edge per package and source name: a
  ## second call returns the edge the first registered. Non-cacheable, in
  ## the `fetch` pool, like every source fetch.
  let id = nimbleSourceFetchId(packageName, s)
  for existing in registeredBuildActions():
    if existing.id == id:
      return existing
  buildAction(
    id = id,
    call = inlineExecCall(@["sh", "-c",
      nimbleSourceFetchScript(projectRoot, s)], projectRoot),
    inputs = @[],
    outputs = @[nimbleSourceStamp(projectRoot, s)],
    pool = "fetch",
    cacheable = false,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = "nimble-source-fetch",
    env = shellFetchRuntimeEnv(),
    toolIdentityRefs = @NimbleFetchTools)

proc shellQuote*(value: string): string =
  ## One single-quoted shell word.
  "'" & value.replace("'", "'\\''") & "'"

proc nimAppCompileScript*(buildDir, nimcache, mainModule: string;
                          searchPaths, nimArgs: seq[string];
                          binaries: seq[(string, string)];
                          env: seq[(string, string)] = @[];
                          prepare = ""): string =
  ## The compile edge's program for a Nim application: `nim c` of
  ## `mainModule` with no nimble directory and no user or parent
  ## configuration, only the vendored closure (`searchPaths`) on the search
  ## path, then the binary staged under `<buildDir>/destdir/usr/bin`.
  ## `binaries` maps the compiled file under `<buildDir>` to its installed
  ## name; `env` is exported first, for what the compile-time code reads;
  ## `prepare` runs before the compile. Exposed for the tests.
  let dest = buildDir / "destdir" / "usr" / "bin"
  result = "set -e; "
  for (key, value) in env:
    result.add("export " & key & "=" & shellQuote(value) & "; ")
  result.add("rm -rf " & shellQuote(buildDir / "destdir") & "; mkdir -p " &
    shellQuote(dest) & " " & shellQuote(nimcache) & "; ")
  result.add(prepare)
  var line = @["nim", "c", "--noNimblePath", "--skipUserCfg",
    "--skipParentCfg", "--hints:off", "--nimcache:" & nimcache]
  for path in searchPaths:
    line.add("--path:" & path)
  line.add(nimArgs)
  if binaries.len > 0:
    line.add("--out:" & buildDir / binaries[0][0])
  line.add(mainModule)
  for i, word in line:
    if i > 0:
      result.add(" ")
    result.add(shellQuote(word))
  result.add("; ")
  for (built, installed) in binaries:
    result.add("cp " & shellQuote(buildDir / built) & " " &
      shellQuote(dest / installed) & "; ")

type
  NimApplication* = object
    ## What one Nim application recipe builds.
    packageName*: string  ## the recipe's private identity, `<name>Source`
    name*: string         ## the selector, an id part
    source*: NimbleSource ## the application's own tree
    mainModule*: string   ## inside `source`'s tree
    nimArgs*: seq[string] ## defines and backend flags, after the paths
    binaries*: seq[(string, string)]
      ## compiled file under the build directory -> installed name; the
      ## first one is the compile's `--out:`
    compileEnv*: seq[(string, string)]
      ## exported before the compile, for what compile-time code reads
    patchScript*: string
      ## Shell run inside a copy of the application's tree before the
      ## compile, which then builds from the copy; empty compiles the
      ## fetched tree itself. The fetched tree is never changed.
    patchTools*: seq[string]
      ## the tools `patchScript` runs, beyond `cp`

proc nimApplicationBuildDir*(app: NimApplication): string =
  ## The build directory, relative to the recipe root and keyed by the
  ## target (`targetKeyedDir`).
  targetKeyedDir(".repro/build/" & app.name)

proc nimApplicationScript*(root, buildDir: string; app: NimApplication;
                           closure: seq[NimbleSource];
                           crossArgs: seq[string]): string =
  ## The compile edge's program for `app` with the vendored `closure`.
  ## With a `patchScript`, the tree is copied to `<buildDir>/tree` and
  ## patched there first. Exposed for the tests.
  var tree = nimbleSourceDir(root, app.source)
  var prepare = ""
  if app.patchScript.len > 0:
    let copy = buildDir / "tree"
    prepare = "rm -rf " & shellQuote(copy) & "; mkdir -p " &
      shellQuote(copy) & "; cp -a " & shellQuote(tree & "/.") & " " &
      shellQuote(copy & "/") & "; (cd " & shellQuote(copy) & " && " &
      app.patchScript & "); "
    tree = copy
  nimAppCompileScript(buildDir, buildDir / "nimcache",
    tree / app.mainModule, closure.mapIt(nimbleSearchPath(root, it)),
    app.nimArgs & crossArgs, app.binaries, app.compileEnv, prepare)

proc emitNimApplication*(app: NimApplication) =
  ## The application's graph: one fetch edge per source (its own tree and
  ## each package of `nimble-vendor.manifest`), one compile edge, and the
  ## install mirror of `<build>/destdir/usr`. A zig target is threaded the
  ## way the `nim-fork` recipe threads it: Nim's `--cpu`/`--os` and clang
  ## pointed at the `cross_zig` wrapper. Inert without a project root (unit
  ## tests).
  let root = activeProviderProjectRoot()
  if root.len == 0:
    return
  let closure = readNimbleVendorManifest(root)
  var fetches = @[emitNimbleSourceFetch(root, app.name, app.source)]
  for dep in closure:
    fetches.add(emitNimbleSourceFetch(root, app.name, dep))
  let zigTarget = activeZigCrossTarget()
  var crossArgs: seq[string]
  var after = fetches
  var tools = @["sh", "nim", "cp", "mkdir", "rm"]
  for tool in app.patchTools:
    if tool notin tools:
      tools.add(tool)
  if zigTarget != nil:
    let cross = zigNimCross(zigTarget, app.name)
    crossArgs = @["--cpu:" & cross.cpu, "--os:" & cross.os, "--cc:clang",
      "--clang.exe:" & cross.ccExe, "--clang.linkerexe:" & cross.ccExe,
      "--filenames:canonical"]
    after.add(cross.wrappers)
    tools.add("zig")
  else:
    requireCrossTargetConsulted(app.name)
    tools.add("gcc")
  let buildDir = nimApplicationBuildDir(app)
  var outputs: seq[string]
  for (_, installed) in app.binaries:
    outputs.add(root / buildDir / "destdir" / "usr" / "bin" / installed)
  let compile = buildAction(
    id = app.name & ".compile" &
      (if zigTarget != nil: "@" & zigTarget.triple else: ""),
    call = inlineExecCall(@["sh", "-c", nimApplicationScript(root,
      root / buildDir, app, closure, crossArgs)], root),
    inputs = fetches.mapIt(it.outputs[0]),
    outputs = outputs,
    deps = after.mapIt(it.id),
    cacheable = true,
    dependencyPolicy = automaticMonitorPolicy(),
    commandStatsId = app.name & ".compile",
    toolIdentityRefs = tools)
  emitInstallTreeMirror(compile, buildDir, "destdir", app.packageName,
    "custom")
