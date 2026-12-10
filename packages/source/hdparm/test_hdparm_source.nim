## Interface and graph-shape tests for the hdparm source recipe.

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

suite "hdparmSource source recipe":
  test "pins the upstream release":
    let spec = registeredFetchSpec("hdparmSource")
    check spec.url == HdparmSourceUrl
    check spec.hashHex == HdparmSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("hdparmSource")
    check versions.len == 1
    check versions[0].version == HdparmVersion
    check versions[0].sourceUrl == HdparmSourceUrl
    check versions[0].sourceRepository == HdparmSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("hdparmSource") ==
      @HdparmNativeBuildDeps
    check registeredBuildDeps("hdparmSource").len == 0
    check registeredRuntimeDeps("hdparmSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildHdparmSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in HdparmMakeVars:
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


  test "publishes the hdparm executable":
    let artifacts = registeredArtifacts("hdparmSource")
    check artifacts.mapIt(it.artifactName) == @["hdparm"]
    check artifacts[0].packageName == "hdparmSource"
    check artifacts[0].kind == dakExecutable
