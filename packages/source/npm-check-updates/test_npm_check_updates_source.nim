## Contract tests for the npm-check-updates source recipe: the pinned
## commit, the committed build closure and the build it emits.

import std/[json, sets, strutils, unittest]

import repro_project_dsl

import ../npm_tree_package
import ../npm_tree_test_support
import ./repro

let lock = readLock(recipeFile(currentSourcePath(),
  "npm-build-closure.package-lock.json"))
let manifest = parseClosureManifest(recipeFile(currentSourcePath(),
  "npm-build-closure.manifest"))

suite "npmCheckUpdatesSource source recipe":
  test "pins the tagged commit":
    let spec = registeredFetchSpec("npmCheckUpdatesSource")
    check spec.kind == dfkGitArchive
    check spec.gitRevision == "161014ec672069303ce6595a4b8663f1245c0db9"
    check spec.hashHex == NcuSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.extractStrip == 0

    let versions = registeredVersions("npmCheckUpdatesSource")
    check versions.len == 1
    check versions[0].version == NcuVersion
    check versions[0].sourceRevision == "v" & NcuVersion
    check versions[0].sourceRepository == NcuSourceRepository

  test "declares node and npm, and nothing to compile for the target":
    check registeredAuthoredNativeBuildDeps("npmCheckUpdatesSource") ==
      @NcuNativeBuildDeps
    check registeredBuildDeps("npmCheckUpdatesSource") == newSeq[string]()
    check registeredRuntimeDeps("npmCheckUpdatesSource") ==
      @[NcuNodeRequirement]

  test "the committed lock is the release's, with no production members":
    check lockRootIs(lock, "npm-check-updates", NcuVersion)
    check productionKeys(lock).len == 0
    check linkEntries(lock).len == 0

  test "the manifest pins what npm ci installs on x86_64 Linux with glibc":
    let installable = installedKeys(lock, "linux", "x64", "glibc")
    # Every pinned archive is a member npm can install here, at the lock's
    # position and URL.
    for problem in manifestMatches(manifest, lock, installable):
      check problem.startsWith("member missing from the manifest: ")
    # What the manifest leaves out is optional: the members only another
    # platform's bindings need (the WebAssembly runtime of the wasm32
    # bindings), which npm does not install when it skips those bindings.
    var pinned = initHashSet[string]()
    for entry in manifest:
      pinned.incl(entry.path)
    for key in installable:
      if key notin pinned:
        check lock["packages"][key]{"optional"}.getBool(false)
    check manifest.len == 921

  test "the build runs upstream's build script and ships what npm pack would":
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildNpmCheckUpdatesSourcePackage()
    let build = treeBuildScript("npmCheckUpdatesSource")
    check undeclaredBuildTools("npmCheckUpdatesSource").len == 0
    check ("npm ci " & NpmTreeBuildCiArgs.join(" ") & ";") in build
    check "--omit=dev" notin build
    check "npm_config_offline=true" in build
    check ("npm run " & NcuBuildScript & ";") in build
    for path in NcuDelivered:
      check ("/src/" & path & "\" \"") in build
    let install = treeInstallScript("npmCheckUpdatesSource")
    check "/usr/lib/node_modules/npm-check-updates\"" in install
    check launcherLine("npm-check-updates", "build/cli.js") in install
    check "/usr/bin/ncu\"" in install
    check "/usr/bin/npm-check-updates\"" in install
