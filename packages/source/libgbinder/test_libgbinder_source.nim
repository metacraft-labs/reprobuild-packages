## Interface and graph-shape tests for the libgbinder source recipe.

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

suite "libgbinderSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("libgbinderSource")
    check spec.url == LibgbinderSourceUrl
    check spec.url.startsWith(LibgbinderSourceRepository & "/archive/refs/tags/")
    check spec.hashHex == LibgbinderSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libgbinderSource")
    check versions.len == 1
    check versions[0].version == LibgbinderVersion
    check versions[0].sourceRevision == LibgbinderVersion
    check versions[0].sourceUrl == LibgbinderSourceUrl
    check versions[0].sourceRepository == LibgbinderSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libgbinderSource") ==
      @LibgbinderNativeBuildDeps
    check registeredBuildDeps("libgbinderSource") == @LibgbinderBuildDeps
    check registeredRuntimeDeps("libgbinderSource") == @LibgbinderBuildDeps

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLibgbinderSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in LibgbinderMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install-dev"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libgbinderSource")
    check artifacts.mapIt(it.artifactName) == @["libGbinder"]
    check artifacts[0].packageName == "libgbinderSource"
    check artifacts[0].kind == dakLibrary

  test "requires the libglibutil release its RPM spec names":
    check "libglibutil >=1.0.83" in registeredBuildDeps("libgbinderSource")
