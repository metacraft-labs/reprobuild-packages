## The `overmind` from-source recipe.
##
## The tag archive, the main package at the module root, the link flags and
## the runtime dependency on tmux are read back below, from the registered
## recipe and from the `go build` command its build step runs. tmux is the
## one dependency here that the build does not need and the program cannot
## run without.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/overmind/repro as overmindInterface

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

suite "overmind source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("overmindSource")
    check spec.kind == dfkTarball
    check spec.url == OvermindSourceUrl
    check spec.url ==
      "https://github.com/DarthSim/overmind/archive/refs/tags/v2.5.1.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == OvermindSourceSha256
    check spec.extractStrip == 1

    let versions = registeredVersions("overmindSource")
    check versions.len == 1
    check versions[0].version == OvermindVersion
    check versions[0].sourceRevision == "v" & OvermindVersion
    check versions[0].sourceUrl == OvermindSourceUrl
    check versions[0].sourceRepository == OvermindSourceRepository

  test "declares go to build and tmux to run":
    check registeredAuthoredNativeBuildDeps("overmindSource") ==
      @OvermindNativeBuildDeps
    check registeredBuildDeps("overmindSource").len == 0
    check registeredRuntimeDeps("overmindSource") == @OvermindRuntimeDeps

  test "publishes the single command":
    let artifacts = registeredArtifacts("overmindSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "overmindSource"
    check artifacts[0].artifactName == "overmind"
    check artifacts[0].kind == dakExecutable

  test "builds the module root with cgo off":
    resetBuildActionRegistry()
    buildOvermindSourcePackage()
    let ids = registeredBuildActions().mapIt(it.id)
    check "go-mod-download-overmindSource" in ids
    let script = buildScript("go-build-overmindSource")
    check "CGO_ENABLED=0 " in script
    check "-ldflags \"-s -w\" " in script
    check script.endsWith("\".\"")

  test "the interface has no archive arm to disagree with":
    # Upstream's Linux binary is a bare `.gz`, which no `tarball` arm can
    # realize; this recipe is the package's only realization.
    var found = 0
    for pkg in registeredPackages():
      if pkg.packageName == "overmind":
        inc found
        check pkg.tarballProvisioning.len == 0
    check found == 1
