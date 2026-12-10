## The `goreman` from-source recipe.
##
## The tag archive, the main package at the module root, the link flags and
## the cgo setting are read back below, from the registered recipe and from
## the `go build` command its build step runs. cgo matters here: upstream's
## own Linux binary is built with it and linked against glibc, and this
## realization is the static one.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/goreman/repro as goremanInterface

proc buildScript(actionId: string): string =
  ## The `sh -c` script of the registered action `actionId`.
  for action in registeredBuildActions():
    if action.id == actionId:
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValue.split('\x1f')
          doAssert argv.len == 3 and argv[0] == "sh" and argv[1] == "-c"
          return argv[2]
  raise newException(KeyError, "no action " & actionId)

suite "goreman source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("goremanSource")
    check spec.kind == dfkTarball
    check spec.url == GoremanSourceUrl
    check spec.url ==
      "https://github.com/mattn/goreman/archive/refs/tags/v0.3.19.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == GoremanSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("goremanSource")
    check versions.len == 1
    check versions[0].version == GoremanVersion
    check versions[0].sourceRevision == "v" & GoremanVersion
    check versions[0].sourceUrl == GoremanSourceUrl
    check versions[0].sourceRepository == GoremanSourceRepository

  test "declares go from the go.mod floor, and nothing at run time":
    check registeredAuthoredNativeBuildDeps("goremanSource") ==
      @GoremanNativeBuildDeps
    check registeredBuildDeps("goremanSource").len == 0
    check registeredRuntimeDeps("goremanSource").len == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("goremanSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "goremanSource"
    check artifacts[0].artifactName == "goreman"
    check artifacts[0].kind == dakExecutable

  test "builds the module root with cgo off":
    resetBuildActionRegistry()
    buildGoremanSourcePackage()
    let ids = registeredBuildActions().mapIt(it.id)
    check "go-mod-download-goremanSource" in ids
    let script = buildScript("go-build-goremanSource")
    check "CGO_ENABLED=0 " in script
    check "-ldflags \"-s -w\" " in script
    check script.endsWith("\".\"")

  test "realizes the version and command the release archive provides":
    var slices = 0
    for pkg in registeredPackages():
      if pkg.packageName == "goreman":
        for slice in pkg.tarballProvisioning:
          inc slices
          check slice.packageId == "goreman@" & GoremanVersion
          check slice.url.contains("/v" & GoremanVersion & "/")
          check slice.executablePath == "goreman"
    check slices == 1
