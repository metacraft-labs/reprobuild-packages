## Interface and graph-shape tests for the dune source recipe.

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

suite "duneSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("duneSource")
    check spec.url == DuneSourceUrl
    check spec.url.startsWith(DuneSourceRepository & "/releases/download/")
    check spec.url.endsWith(".tbz")
    check spec.hashHex == DuneSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("duneSource")
    check versions.len == 1
    check versions[0].version == DuneVersion
    check versions[0].sourceRevision == DuneVersion
    check versions[0].sourceUrl == DuneSourceUrl
    check versions[0].sourceRepository == DuneSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("duneSource") ==
      @DuneNativeBuildDeps
    check registeredBuildDeps("duneSource").len == 0
    check registeredRuntimeDeps("duneSource").len == 0

  test "builds the release goal and installs through dune install":
    resetBuildActionRegistry()
    buildDuneSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in DuneMakeVars:
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
        check ".DEFAULT_GOAL=release" in vars
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
        for value in DuneInstallVars:
          check value in vars
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes the dune executable":
    let artifacts = registeredArtifacts("duneSource")
    check artifacts.mapIt(it.artifactName) == @["dune"]
    check artifacts[0].packageName == "duneSource"
    check artifacts[0].kind == dakExecutable
