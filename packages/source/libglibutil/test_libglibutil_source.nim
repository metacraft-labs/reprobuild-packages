## Interface and graph-shape tests for the libglibutil source recipe.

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

suite "libglibutilSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("libglibutilSource")
    check spec.url == LibglibutilSourceUrl
    check spec.url.startsWith(LibglibutilSourceRepository & "/archive/refs/tags/")
    check spec.hashHex == LibglibutilSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libglibutilSource")
    check versions.len == 1
    check versions[0].version == LibglibutilVersion
    check versions[0].sourceRevision == LibglibutilVersion
    check versions[0].sourceUrl == LibglibutilSourceUrl
    check versions[0].sourceRepository == LibglibutilSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("libglibutilSource") ==
      @LibglibutilNativeBuildDeps
    check registeredBuildDeps("libglibutilSource") == @LibglibutilBuildDeps
    check registeredRuntimeDeps("libglibutilSource") == @LibglibutilBuildDeps

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildLibglibutilSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in LibglibutilMakeVars:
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
    let artifacts = registeredArtifacts("libglibutilSource")
    check artifacts.mapIt(it.artifactName) == @["libGlibutil"]
    check artifacts[0].packageName == "libglibutilSource"
    check artifacts[0].kind == dakLibrary
