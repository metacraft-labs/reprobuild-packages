## Interface and graph-shape tests for the inxi source recipe.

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

suite "inxiSource source recipe":
  test "pins the upstream release":
    let spec = registeredFetchSpec("inxiSource")
    check spec.url == InxiSourceUrl
    check spec.hashHex == InxiSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("inxiSource")
    check versions.len == 1
    check versions[0].version == InxiVersion
    check versions[0].sourceUrl == InxiSourceUrl
    check versions[0].sourceRepository == InxiSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("inxiSource") ==
      @InxiNativeBuildDeps
    check registeredBuildDeps("inxiSource").len == 0
    check registeredRuntimeDeps("inxiSource") == @InxiRuntimeDeps

  test "installs through make without a configure step":
    resetBuildActionRegistry()
    buildInxiSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      discard vars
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
    for patch in InxiSrcPatches:
      check anyArgumentContains(patch)

  test "publishes the inxi executable":
    let artifacts = registeredArtifacts("inxiSource")
    check artifacts.mapIt(it.artifactName) == @["inxi"]
    check artifacts[0].packageName == "inxiSource"
    check artifacts[0].kind == dakExecutable

  test "the written Makefile installs the script and its man page":
    check InxiSrcPatches.len == 1
    check "$(DESTDIR)/usr/bin/inxi" in InxiSrcPatches[0]
    check "$(DESTDIR)/usr/share/man/man1/inxi.1" in InxiSrcPatches[0]
    check InxiSrcPatches[0].endsWith("> ./src/Makefile")
