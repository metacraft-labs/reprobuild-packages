## Interface and graph-shape tests for the toilet source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  resetBuildActionRegistry()
  buildToiletSourcePackage()
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for argument in action.call.arguments:
        if argument.name == "argv":
          let argv = argument.encodedValue.split('\x1f')
          if argv.len >= 3:
            return argv[2]
  raise newException(ValueError, "toilet configure action is missing")

suite "toiletSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("toiletSource")
    check spec.url == ToiletSourceUrl
    check spec.url.endsWith("/toilet-" & ToiletVersion & ".tar.gz")
    check spec.hashHex == ToiletSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("toiletSource")
    check versions.len == 1
    check versions[0].version == ToiletVersion
    check versions[0].sourceRevision == ToiletVersion
    check versions[0].sourceUrl == ToiletSourceUrl
    check versions[0].sourceRepository == ToiletSourceRepository

  test "builds against libcaca from this catalog":
    check registeredAuthoredNativeBuildDeps("toiletSource") ==
      @ToiletNativeBuildDeps
    check registeredBuildDeps("toiletSource") == @ToiletBuildDeps
    check registeredRuntimeDeps("toiletSource") == @ToiletBuildDeps
    for tool in ["awk", "cmp", "diff", "pkg-config"]:
      check tool notin registeredBuildDeps("toiletSource")
      check tool notin registeredRuntimeDeps("toiletSource")

  test "runs the release configure with only the prefix":
    let script = configureScript()
    check "/configure --prefix=/usr" in script
    check "--enable-" notin script
    check "--disable-" notin script

  test "publishes the toilet executable":
    let artifacts = registeredArtifacts("toiletSource")
    check artifacts.mapIt(it.artifactName) == @["toilet"]
    check artifacts[0].kind == dakExecutable
    check artifacts[0].packageName == "toiletSource"
