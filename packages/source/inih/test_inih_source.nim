## Interface and graph-shape tests for the inih source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

suite "inihSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("inihSource")
    check spec.url == InihSourceUrl
    check spec.url.startsWith(InihSourceRepository & "/archive/refs/tags/r")
    check spec.hashHex == InihSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("inihSource")
    check versions.len == 1
    check versions[0].version == InihVersion
    check versions[0].sourceRevision == "r" & InihVersion
    check versions[0].sourceUrl == InihSourceUrl
    check versions[0].sourceRepository == InihSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("inihSource") ==
      @InihNativeBuildDeps
    check registeredBuildDeps("inihSource").len == 0
    check registeredRuntimeDeps("inihSource").len == 0

  test "configures a shared library without the test programs":
    resetBuildActionRegistry()
    buildInihSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in InihConfigureOptions:
      check option in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "publishes the C library and the C++ wrapper":
    let artifacts = registeredArtifacts("inihSource")
    check artifacts.mapIt(it.artifactName) == @["libinih", "libINIReader"]
    for artifact in artifacts:
      check artifact.packageName == "inihSource"
      check artifact.kind == dakLibrary
