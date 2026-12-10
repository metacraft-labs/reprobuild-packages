## Interface and graph-shape tests for the game-devices-udev source recipe.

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

suite "gameDevicesUdevSource source recipe":
  test "pins the Codeberg archive of the release tag":
    let spec = registeredFetchSpec("gameDevicesUdevSource")
    check spec.url == GameDevicesUdevSourceUrl
    check spec.url ==
      "https://codeberg.org/fabiscafe/game-devices-udev/archive/1.1.tar.gz"
    check spec.hashHex == GameDevicesUdevSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("gameDevicesUdevSource")
    check versions.len == 1
    check versions[0].version == GameDevicesUdevVersion
    check versions[0].sourceRevision == "1.1"
    check versions[0].sourceUrl == GameDevicesUdevSourceUrl
    check versions[0].sourceRepository == GameDevicesUdevSourceRepository

  test "is data: Meson and Ninja, no compiler and no libraries":
    check registeredAuthoredNativeBuildDeps("gameDevicesUdevSource") ==
      @GameDevicesUdevNativeBuildDeps
    for dep in registeredAuthoredNativeBuildDeps("gameDevicesUdevSource"):
      check not dep.startsWith("gcc")
    check registeredBuildDeps("gameDevicesUdevSource").len == 0
    check registeredRuntimeDeps("gameDevicesUdevSource").len == 0

  test "keeps every upstream rule and the uinput rule at their defaults":
    resetBuildActionRegistry()
    buildGameDevicesUdevSourcePackage()
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("prefix").encodedValue == "/usr"
    for option in setupAction.argByName("options").encodedValues():
      check not option.startsWith("uinput_dev_early_creation")
      check not option.startsWith("udev_priority")
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]
    check GameDevicesUdevRulesDir == "usr/lib/udev/rules.d"

  test "publishes the rules as one files collection":
    let artifacts = registeredArtifacts("gameDevicesUdevSource")
    check artifacts.mapIt(it.artifactName) == @["udevRules"]
    check artifacts[0].packageName == "gameDevicesUdevSource"
    check artifacts[0].kind == dakFiles
