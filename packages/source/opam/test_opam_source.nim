## Interface and graph-shape tests for the opam source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action.call.arguments.mapIt(it.encodedValue).join(" ")
  raise newException(ValueError, "configure action is missing")

suite "opamSource source recipe":
  test "pins the opam-full release asset":
    let spec = registeredFetchSpec("opamSource")
    check spec.url == OpamSourceUrl
    check spec.url.startsWith(OpamSourceRepository & "/releases/download/" &
      OpamVersion & "/opam-full-")
    check spec.hashHex == OpamSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("opamSource")
    check versions.len == 1
    check versions[0].version == OpamVersion
    check versions[0].sourceRevision == OpamVersion
    check versions[0].sourceUrl == OpamSourceUrl
    check versions[0].sourceRepository == OpamSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("opamSource") ==
      @OpamNativeBuildDeps
    check registeredBuildDeps("opamSource").len == 0
    check registeredRuntimeDeps("opamSource") == @["curl", "tar", "patch"]

  test "the mccs switch mirrors Nixpkgs, on by default":
    check readConfigurable[bool]("package.opamSource.mccs") == true
    check opamConfigureOptions(true) ==
      @OpamConfigureOptions & @[OpamMccsOption]
    check opamConfigureOptions(false) ==
      @OpamConfigureOptions & @[OpamNoMccsOption]

  test "configures the vendored build in the source tree":
    resetBuildActionRegistry()
    buildOpamSourcePackage()
    let script = configureScript()
    check "--prefix=/usr" in script
    for option in OpamConfigureOptions:
      check option in script
    check OpamMccsOption in script
    var makes = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName == "make":
        inc makes
    check makes == 2

  test "publishes opam and opam-installer":
    let artifacts = registeredArtifacts("opamSource")
    check artifacts.mapIt(it.artifactName) == @["opam", "opam-installer"]
    for artifact in artifacts:
      check artifact.packageName == "opamSource"
      check artifact.kind == dakExecutable
