## Interface and graph-shape tests for the lcov source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/lcov/repro as lcovInterface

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

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "lcovSource source recipe":
  test "pins upstream's v1.16 release archive":
    let spec = registeredFetchSpec("lcovSource")
    check spec.url == LcovSourceUrl
    check spec.url ==
      "https://github.com/linux-test-project/lcov/releases/download/" &
        "v1.16/lcov-1.16.tar.gz"
    check spec.hashHex == LcovSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("lcovSource")
    check versions.len == 1
    check versions[0].version == LcovVersion
    check versions[0].sourceRevision == "v1.16"
    check versions[0].sourceUrl == LcovSourceUrl
    check versions[0].sourceRepository == LcovSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("lcovSource") ==
      @LcovNativeBuildDeps
    check registeredBuildDeps("lcovSource").len == 0
    check registeredRuntimeDeps("lcovSource") == @LcovRuntimeDeps

  test "installs with the archive's version and an env-resolved perl":
    resetBuildActionRegistry()
    buildLcovSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in LcovMakeVars:
        check value in vars
      # An empty LCOV_PERL_PATH keeps `#!/usr/bin/env perl`: the installed
      # scripts must not name the build host's interpreter.
      check "LCOV_PERL_PATH=" in vars
      check not vars.anyIt(it.startsWith("LCOV_PERL_PATH=/"))
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake", "cargo"]

  test "publishes every lcov tool":
    let artifacts = registeredArtifacts("lcovSource")
    check artifacts.mapIt(it.artifactName) == @LcovExecutables
    for artifact in artifacts:
      check artifact.packageName == "lcovSource"
      check artifact.kind == dakExecutable

suite "lcov interface":
  test "is a name-only identity: upstream publishes no Linux binary":
    let pkg = interfaceNamed("lcov")
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 0
