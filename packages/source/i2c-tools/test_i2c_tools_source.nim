## Interface and graph-shape tests for the i2c-tools source recipe.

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

const ExpectedTools = ["i2cdetect", "i2cdump", "i2cget", "i2cset", "i2ctransfer"]

suite "i2cToolsSource source recipe":
  test "pins the kernel.org release tarball":
    let spec = registeredFetchSpec("i2cToolsSource")
    check spec.url == I2cToolsSourceUrl
    check spec.url.startsWith(
      "https://www.kernel.org/pub/software/utils/i2c-tools/")
    check spec.url.endsWith("/i2c-tools-" & I2cToolsVersion & ".tar.xz")
    check spec.hashHex == I2cToolsSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("i2cToolsSource")
    check versions.len == 1
    check versions[0].version == I2cToolsVersion
    check versions[0].sourceRevision == "v" & I2cToolsVersion
    check versions[0].sourceUrl == I2cToolsSourceUrl
    check versions[0].sourceRepository == I2cToolsSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("i2cToolsSource") ==
      @I2cToolsNativeBuildDeps
    check registeredBuildDeps("i2cToolsSource").len == 0
    check registeredRuntimeDeps("i2cToolsSource") == @I2cToolsRuntimeDeps

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildI2cToolsSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in I2cToolsMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes libi2c and the five bus tools":
    let artifacts = registeredArtifacts("i2cToolsSource")
    check artifacts.mapIt(it.artifactName) == @["libi2c"] & @ExpectedTools
    for artifact in artifacts:
      check artifact.packageName == "i2cToolsSource"
    check artifacts[0].kind == dakLibrary
    for artifact in artifacts[1 .. ^1]:
      check artifact.kind == dakExecutable
