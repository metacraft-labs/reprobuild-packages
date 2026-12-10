## Contract tests for the http-server source recipe: the pinned release, the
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

suite "httpServerSource source recipe":
  test "pins the release archive":
    let spec = registeredFetchSpec("httpServerSource")
    check spec.url ==
      "https://registry.npmjs.org/http-server/-/http-server-14.1.1.tgz"
    check spec.hashHex == HttpServerSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("httpServerSource")
    check versions.len == 1
    check versions[0].version == HttpServerVersion
    check versions[0].sourceRevision == "v" & HttpServerVersion
    check versions[0].sourceUrl == HttpServerSourceUrl
    check versions[0].sourceRepository == HttpServerSourceRepository

  test "declares node and npm, and nothing to compile":
    check registeredAuthoredNativeBuildDeps("httpServerSource") ==
      @HttpServerNativeBuildDeps
    check registeredBuildDeps("httpServerSource") == newSeq[string]()
    check registeredRuntimeDeps("httpServerSource") ==
      @[HttpServerNodeRequirement]

  test "the committed lock is the release's":
    check lockRootIs(lock, "http-server", HttpServerVersion)

  test "the manifest pins exactly the lock's production closure":
    check manifestMatchesLock(manifest, lock).len == 0
    check manifest.len == 38

  test "the production closure is plain JavaScript from the registry":
    check productionMembersNeedingMoreThanFiles(lock).len == 0
    check linkEntries(lock).len == 0

  test "the build installs the production closure offline and the man page":
    resetBuildActionRegistry()
    resetTargetExportRegistry()
    buildHttpServerSourcePackage()
    let build = treeBuildScript("httpServerSource")
    check undeclaredBuildTools("httpServerSource").len == 0
    check ("npm ci " & NpmTreeCiArgs.join(" ")) in build
    check "npm_config_offline=true" in build
    let install = treeInstallScript("httpServerSource")
    check "/usr/lib/node_modules/http-server\"" in install
    check launcherLine("http-server", "bin/http-server") in install
    check "/usr/share/man/man1\"" in install
    check "/doc/http-server.1\"" in install
