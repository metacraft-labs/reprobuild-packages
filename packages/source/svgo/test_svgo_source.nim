## Contract tests for the SVGO source recipe: the pinned release, the
## committed build closure and the build it emits.

import std/[strutils, unittest]

import repro_project_dsl

import ../npm_tree_package
import ../npm_tree_test_support
import ./repro

let lock = readLock(recipeFile(currentSourcePath(),
  "npm-build-closure.package-lock.json"))
let manifest = parseClosureManifest(recipeFile(currentSourcePath(),
  "npm-build-closure.manifest"))

suite "svgoSource source recipe":
  test "pins the release archive":
    let spec = registeredFetchSpec("svgoSource")
    check spec.url == "https://registry.npmjs.org/svgo/-/svgo-4.1.0.tgz"
    check spec.hashHex == SvgoSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("svgoSource")
    check versions.len == 1
    check versions[0].version == SvgoVersion
    check versions[0].sourceRevision == "v" & SvgoVersion
    check versions[0].sourceUrl == SvgoSourceUrl
    check versions[0].sourceRepository == SvgoSourceRepository

  test "declares node and npm, and nothing to compile":
    check registeredAuthoredNativeBuildDeps("svgoSource") ==
      @SvgoNativeBuildDeps
    check registeredBuildDeps("svgoSource") == newSeq[string]()
    check registeredRuntimeDeps("svgoSource") == @[SvgoNodeRequirement]

  test "the committed lock is the release's":
    check lockRootIs(lock, "svgo", SvgoVersion)

  test "the manifest pins exactly the lock's production closure":
    check manifestMatchesLock(manifest, lock).len == 0
    check manifest.len == 18

  test "the production closure is plain JavaScript from the registry":
    check productionMembersNeedingMoreThanFiles(lock).len == 0
    check linkEntries(lock).len == 0

  test "the build installs the production closure offline, without prebuilts":
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildSvgoSourcePackage()
    let build = treeBuildScript("svgoSource")
    check undeclaredBuildTools("svgoSource").len == 0
    check ("npm ci " & NpmTreeCiArgs.join(" ")) in build
    check "npm_config_offline=true" in build
    for path in SvgoPrebuiltPaths:
      check ("rm -rf \"" & path & "\";") in build
    let install = treeInstallScript("svgoSource")
    check "/usr/lib/node_modules/svgo\"" in install
    check launcherLine("svgo", "bin/svgo.js") in install
