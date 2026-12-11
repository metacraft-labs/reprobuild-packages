## Interface and graph-shape tests for the zix source recipe.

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

suite "zixSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("zixSource")
    check spec.url == ZixSourceUrl
    check spec.url == "https://download.drobilla.net/zix-0.8.2.tar.xz"
    check spec.hashHex == ZixSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("zixSource")
    check versions.len == 1
    check versions[0].version == ZixVersion
    check versions[0].sourceRevision == "v" & ZixVersion
    check versions[0].sourceUrl == ZixSourceUrl
    check versions[0].sourceRepository == ZixSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("zixSource") ==
      @ZixNativeBuildDeps
    check registeredBuildDeps("zixSource").len == 0
    check registeredRuntimeDeps("zixSource").len == 0

  test "configures Meson without docs, tests, benchmarks or subproject fallbacks":
    resetBuildActionRegistry()
    buildZixSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in ZixConfigureOptions:
      check option in options
    check "libdir=lib" in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("zixSource")
    check artifacts.mapIt(it.artifactName) == @["libZix"]
    check artifacts[0].packageName == "zixSource"
    check artifacts[0].kind == dakLibrary
