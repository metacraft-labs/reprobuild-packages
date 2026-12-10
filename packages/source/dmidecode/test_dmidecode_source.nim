## Interface and graph-shape tests for the dmidecode source recipe.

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

suite "dmidecodeSource source recipe":
  test "pins the upstream release":
    let spec = registeredFetchSpec("dmidecodeSource")
    check spec.url == DmidecodeSourceUrl
    check spec.hashHex == DmidecodeSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("dmidecodeSource")
    check versions.len == 1
    check versions[0].version == DmidecodeVersion
    check versions[0].sourceUrl == DmidecodeSourceUrl
    check versions[0].sourceRepository == DmidecodeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("dmidecodeSource") ==
      @DmidecodeNativeBuildDeps
    check registeredBuildDeps("dmidecodeSource").len == 0
    check registeredRuntimeDeps("dmidecodeSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildDmidecodeSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in DmidecodeMakeVars:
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
    for patch in DmidecodeSrcPatches:
      check anyArgumentContains(patch)

  test "publishes the dmidecode executable":
    let artifacts = registeredArtifacts("dmidecodeSource")
    check artifacts.mapIt(it.artifactName) == @["dmidecode"]
    check artifacts[0].packageName == "dmidecodeSource"
    check artifacts[0].kind == dakExecutable

  test "installs the completions whatever the build host has":
    check DmidecodeSrcPatches.len == 1
    check "if true ; then" in DmidecodeSrcPatches[0]
    check "compdir=/usr/share/bash-completion/completions" in DmidecodeMakeVars
