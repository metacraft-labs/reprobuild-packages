## Interface and graph-shape tests for the lv2 source recipe.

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

suite "lv2Source source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("lv2Source")
    check spec.url == Lv2SourceUrl
    check spec.url == "https://lv2plug.in/spec/lv2-1.18.10.tar.xz"
    check spec.hashHex == Lv2SourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lv2Source")
    check versions.len == 1
    check versions[0].version == Lv2Version
    check versions[0].sourceRevision == "v" & Lv2Version
    check versions[0].sourceUrl == Lv2SourceUrl
    check versions[0].sourceRepository == Lv2SourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lv2Source") ==
      @Lv2NativeBuildDeps
    check registeredBuildDeps("lv2Source").len == 0
    check registeredRuntimeDeps("lv2Source").len == 0

  test "configures Meson without docs, tests or subproject fallbacks":
    resetBuildActionRegistry()
    buildLv2SourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in Lv2ConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the specification as one files collection":
    let artifacts = registeredArtifacts("lv2Source")
    check artifacts.mapIt(it.artifactName) == @["lv2Specification"]
    check artifacts[0].packageName == "lv2Source"
