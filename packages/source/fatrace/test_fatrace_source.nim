## Interface and graph-shape tests for the fatrace source recipe.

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

suite "fatraceSource source recipe":
  test "pins the upstream tag archive":
    let spec = registeredFetchSpec("fatraceSource")
    check spec.url == FatraceSourceUrl
    check spec.url.startsWith(FatraceSourceRepository & "/archive/refs/tags/")
    check spec.hashHex == FatraceSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("fatraceSource")
    check versions.len == 1
    check versions[0].version == FatraceVersion
    check versions[0].sourceRevision == FatraceVersion
    check versions[0].sourceUrl == FatraceSourceUrl
    check versions[0].sourceRepository == FatraceSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("fatraceSource") ==
      @FatraceNativeBuildDeps
    check registeredBuildDeps("fatraceSource").len == 0
    check registeredRuntimeDeps("fatraceSource").len == 0

  test "drives the upstream Makefile without a configure step":
    resetBuildActionRegistry()
    buildFatraceSourcePackage()
    let actions = makeActions()
    var builds, installs = 0
    for action in actions:
      let vars = action.argByName("vars").encodedValues()
      for value in FatraceMakeVars:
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

  test "publishes the tracer and its power report helper":
    let artifacts = registeredArtifacts("fatraceSource")
    check artifacts.mapIt(it.artifactName) == @FatraceExecutables
    for artifact in artifacts:
      check artifact.packageName == "fatraceSource"
      check artifact.kind == dakExecutable
