## The `reflex` from-source recipe.
##
## The tag archive, the main package at the module root and the link flags
## are read back below, from the registered recipe and from the `go build`
## command its build step runs.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/reflex/repro as reflexInterface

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

suite "reflex source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("reflexSource")
    check spec.kind == dfkTarball
    check spec.url == ReflexSourceUrl
    check spec.url ==
      "https://github.com/cespare/reflex/archive/refs/tags/v0.3.2.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ReflexSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("reflexSource")
    check versions.len == 1
    check versions[0].version == ReflexVersion
    check versions[0].sourceRevision == "v" & ReflexVersion
    check versions[0].sourceUrl == ReflexSourceUrl
    check versions[0].sourceRepository == ReflexSourceRepository

  test "declares go from the go.mod floor, and nothing at run time":
    check registeredAuthoredNativeBuildDeps("reflexSource") ==
      @ReflexNativeBuildDeps
    check registeredBuildDeps("reflexSource").len == 0
    check registeredRuntimeDeps("reflexSource").len == 0

  test "publishes the single command":
    let artifacts = registeredArtifacts("reflexSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "reflexSource"
    check artifacts[0].artifactName == "reflex"
    check artifacts[0].kind == dakExecutable

  test "builds the module root with cgo off":
    resetBuildActionRegistry()
    buildReflexSourcePackage()
    let ids = registeredBuildActions().mapIt(it.id)
    check "go-mod-download-reflexSource" in ids
    let script = buildScript("go-build-reflexSource")
    check "CGO_ENABLED=0 " in script
    check "-ldflags \"-s -w\" " in script
    check script.endsWith("\".\"")

  test "realizes the version and command the release archive provides":
    var slices = 0
    for pkg in registeredPackages():
      if pkg.packageName == "reflex":
        for slice in pkg.tarballProvisioning:
          inc slices
          check slice.packageId == "reflex@" & ReflexVersion
          check slice.url.contains("/v" & ReflexVersion & "/")
          check slice.executablePath == "reflex"
    check slices == 1
