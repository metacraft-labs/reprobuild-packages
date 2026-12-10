## The `mage` from-source recipe.
##
## The tag archive, the main package at the module root and the link flags
## are read back below, from the registered recipe and from the `go build`
## command its build step runs. The flags matter here because the `-X`
## flags other packagers pass for mage name variables that no longer exist
## at this release: a recipe that copied them would compile and change
## nothing.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/mage/repro" as mageInterface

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

suite "mage source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("mageSource")
    check spec.kind == dfkTarball
    check spec.url == MageSourceUrl
    check spec.url ==
      "https://github.com/magefile/mage/archive/refs/tags/v1.17.2.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == MageSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("mageSource")
    check versions.len == 1
    check versions[0].version == MageVersion
    check versions[0].sourceRevision == "v" & MageVersion
    check versions[0].sourceUrl == MageSourceUrl
    check versions[0].sourceRepository == MageSourceRepository

  test "declares go from the go.mod floor, and nothing at run time":
    check registeredAuthoredNativeBuildDeps("mageSource") ==
      @MageNativeBuildDeps
    check registeredBuildDeps("mageSource").len == 0
    check registeredRuntimeDeps("mageSource").len == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("mageSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "mageSource"
    check artifacts[0].artifactName == "mage"
    check artifacts[0].kind == dakExecutable

  test "builds the module root with cgo off and no dead -X flags":
    resetBuildActionRegistry()
    buildMageSourcePackage()
    let ids = registeredBuildActions().mapIt(it.id)
    check "go-mod-download-mageSource" in ids
    let script = buildScript("go-build-mageSource")
    check "CGO_ENABLED=0 " in script
    check "-ldflags \"-s -w\" " in script
    check "-X " notin script
    check script.endsWith("\".\"")

  test "realizes the version and command the release archive provides":
    var slices = 0
    for pkg in registeredPackages():
      if pkg.packageName == "mage":
        for slice in pkg.tarballProvisioning:
          inc slices
          check slice.packageId == "mage@" & MageVersion
          check slice.url.contains("/v" & MageVersion & "/")
          check slice.executablePath == "mage"
    check slices == 1
