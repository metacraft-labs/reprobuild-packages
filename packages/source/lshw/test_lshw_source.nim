## Interface and graph-shape tests for the lshw source recipe.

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

proc anyArgumentContains(text: string): bool =
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if text in arg.encodedValue:
        return true
  false

suite "lshwSource source recipe":
  test "pins the upstream release":
    let spec = registeredFetchSpec("lshwSource")
    check spec.url == LshwSourceUrl
    check spec.hashHex == LshwSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lshwSource")
    check versions.len == 1
    check versions[0].version == LshwVersion
    check versions[0].sourceUrl == LshwSourceUrl
    check versions[0].sourceRepository == LshwSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lshwSource") ==
      @LshwNativeBuildDeps
    check registeredBuildDeps("lshwSource").len == 0
    check registeredRuntimeDeps("lshwSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLshwSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in LshwMakeVars:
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


  test "publishes the lshw executable":
    let artifacts = registeredArtifacts("lshwSource")
    check artifacts.mapIt(it.artifactName) == @["lshw"]
    check artifacts[0].packageName == "lshwSource"
    check artifacts[0].kind == dakExecutable

  test "keeps lshw off the network and names its version":
    check "NO_VERSION_CHECK=1" in LshwMakeVars
    check ("VERSION=" & LshwVersion) in LshwMakeVars
