## Interface and graph-shape tests for the OCaml compiler source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action
  raise newException(ValueError, "configure action is missing")

proc configureScript(): string =
  configureAction().call.arguments.mapIt(it.encodedValue).join(" ")

suite "ocamlSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("ocamlSource")
    check spec.url == OcamlSourceUrl
    check spec.url.startsWith(OcamlSourceRepository & "/releases/download/" &
      OcamlVersion & "/")
    check spec.hashHex == OcamlSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("ocamlSource")
    check versions.len == 1
    check versions[0].version == OcamlVersion
    check versions[0].sourceRevision == OcamlVersion
    check versions[0].sourceUrl == OcamlSourceUrl
    check versions[0].sourceRepository == OcamlSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("ocamlSource") ==
      @OcamlNativeBuildDeps
    check registeredBuildDeps("ocamlSource").len == 0
    check registeredRuntimeDeps("ocamlSource").len == 0

  test "configure options mirror the Nixpkgs switches, off by default":
    check ocamlConfigureOptions(false, false) == @OcamlConfigureOptions
    check OcamlFlambdaOption in ocamlConfigureOptions(true, false)
    check OcamlFramePointersOption notin ocamlConfigureOptions(true, false)
    check OcamlFramePointersOption in ocamlConfigureOptions(false, true)
    check readConfigurable[bool]("package.ocamlSource.flambda") == false
    check readConfigurable[bool]("package.ocamlSource.framePointers") == false

  test "configures in the source tree with the relocatable options":
    resetBuildActionRegistry()
    buildOcamlSourcePackage()
    let script = configureScript()
    check "--prefix=/usr" in script
    for option in OcamlConfigureOptions:
      check option in script
    check OcamlFlambdaOption notin script
    check OcamlFramePointersOption notin script
    var makes = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName == "make":
        inc makes
    check makes == 2

  test "publishes the compiler executables":
    let artifacts = registeredArtifacts("ocamlSource")
    check artifacts.mapIt(it.artifactName) == @OcamlExecutables
    for artifact in artifacts:
      check artifact.packageName == "ocamlSource"
      check artifact.kind == dakExecutable
