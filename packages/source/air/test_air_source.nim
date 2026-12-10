## The `air` from-source recipe.
##
## `air -v` reports the stamped version only when both `main.airVersion` and
## `main.goVersion` are set, and the second names the Go toolchain, so the
## stamp and the `go` the recipe declares must agree. That is checked below
## along with the tag archive and the `go build` command the build step
## runs.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/air/repro as airInterface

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

suite "air source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("airSource")
    check spec.kind == dfkTarball
    check spec.url == AirSourceUrl
    check spec.url ==
      "https://github.com/air-verse/air/archive/refs/tags/v1.67.5.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == AirSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("airSource")
    check versions.len == 1
    check versions[0].version == AirVersion
    check versions[0].sourceRevision == "v" & AirVersion
    check versions[0].sourceUrl == AirSourceUrl
    check versions[0].sourceRepository == AirSourceRepository

  test "declares one go, the one the version stamp names":
    check registeredAuthoredNativeBuildDeps("airSource") ==
      @AirNativeBuildDeps
    check AirNativeBuildDeps == ["go ==" & AirGoVersion]
    check registeredBuildDeps("airSource").len == 0
    check registeredRuntimeDeps("airSource").len == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("airSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "airSource"
    check artifacts[0].artifactName == "air"
    check artifacts[0].kind == dakExecutable

  test "builds the module root with cgo off and both version stamps":
    resetBuildActionRegistry()
    buildAirSourcePackage()
    let ids = registeredBuildActions().mapIt(it.id)
    check "go-mod-download-airSource" in ids
    let script = buildScript("go-build-airSource")
    check "CGO_ENABLED=0 " in script
    check "-ldflags \"" & AirLdflags & "\"" in script
    # Either stamp alone is ignored by `air -v`.
    check "-X main.airVersion=1.67.5 " in AirLdflags
    check AirLdflags.endsWith("-X main.goVersion=" & AirGoVersion)
    check script.endsWith("\".\"")

  test "realizes the version and command the release archive provides":
    var slices = 0
    for pkg in registeredPackages():
      if pkg.packageName == "air":
        for slice in pkg.tarballProvisioning:
          inc slices
          check slice.packageId == "air@" & AirVersion
          check slice.url.contains("/v" & AirVersion & "/")
          check slice.executablePath == "air"
    check slices == 1
