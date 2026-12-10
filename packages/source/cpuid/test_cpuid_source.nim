## Interface and graph-shape tests for the cpuid source recipe.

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

suite "cpuidSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("cpuidSource")
    check spec.url == CpuidSourceUrl
    check spec.url ==
      "https://www.etallen.com/cpuid/cpuid-20260503.src.tar.gz"
    check spec.hashHex == CpuidSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cpuidSource")
    check versions.len == 1
    check versions[0].version == CpuidVersion
    check versions[0].sourceRevision == CpuidVersion
    check versions[0].sourceUrl == CpuidSourceUrl
    check versions[0].sourceRepository == CpuidSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("cpuidSource") ==
      @CpuidNativeBuildDeps
    check registeredBuildDeps("cpuidSource").len == 0
    check registeredRuntimeDeps("cpuidSource") == @CpuidRuntimeDeps

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildCpuidSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in CpuidMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        # The Makefile's BUILDROOT defaults to DESTDIR.
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the program":
    let artifacts = registeredArtifacts("cpuidSource")
    check artifacts.mapIt(it.artifactName) == @["cpuid"]
    check artifacts[0].packageName == "cpuidSource"
    check artifacts[0].kind == dakExecutable
