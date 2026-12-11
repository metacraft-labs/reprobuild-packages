## Contract tests for the ne source recipe and its canonical interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/ne/repro as neInterface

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

suite "neSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("neSource")
    check spec.url == NeSourceUrl
    check spec.url == "https://github.com/vigna/ne/archive/refs/tags/3.3.4.tar.gz"
    check spec.hashHex == NeSourceHash
    check spec.hashHex ==
      "6958b5cd051d85dcdebbf45aeed2af077346a58d1d18ad14e1db477ce5519d29"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("neSource")
    check versions.len == 1
    check versions[0].version == NeVersion
    check versions[0].sourceRevision == NeVersion
    check versions[0].sourceUrl == NeSourceUrl
    check versions[0].sourceRepository == NeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("neSource") == @NeNativeBuildDeps
    check registeredBuildDeps("neSource") == @NeBuildDeps
    check registeredRuntimeDeps("neSource") == @NeBuildDeps
    # The command tables are generated from the texinfo manual.
    check "texinfo" in NeNativeBuildDeps
    check "perl" in NeNativeBuildDeps

  test "drives the upstream makefile without a configure step":
    resetBuildActionRegistry()
    buildNeSourcePackage()
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let vars = action.argByName("vars").encodedValues()
      for value in NeMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "stamps the release date, not the build date":
    check NeSrcPatches.anyIt("SOURCE_DATE_EPOCH" in it and "version.pl" in it)
    check NeSourceDateEpoch == "1738860744"

  test "publishes the editor":
    let artifacts = registeredArtifacts("neSource")
    check artifacts.mapIt(it.artifactName) == @["ne"]
    check artifacts[0].packageName == "neSource"
    check artifacts[0].kind == dakExecutable

suite "ne interface":
  test "is declared once, with no prebuilt realization":
    let hits = registeredPackages().filterIt(it.packageName == "ne")
    check hits.len == 1
    check hits[0].tarballProvisioning.len == 0
