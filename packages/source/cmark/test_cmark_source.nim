## Interface and graph-shape tests for the cmark source recipe.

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

proc configureCacheVars(): seq[string] =
  resetBuildActionRegistry()
  resetTargetExportRegistry()
  buildCmarkSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "cmake configure action not found")

suite "cmarkSource source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("cmarkSource")
    check spec.url == CmarkSourceUrl
    check spec.url ==
      "https://github.com/commonmark/cmark/archive/refs/tags/0.31.2.tar.gz"
    check spec.hashHex == CmarkSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cmarkSource")
    check versions.len == 1
    check versions[0].version == CmarkVersion
    check versions[0].sourceRevision == CmarkVersion
    check versions[0].sourceUrl == CmarkSourceUrl
    check versions[0].sourceRepository == CmarkSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("cmarkSource") ==
      @CmarkNativeBuildDeps
    check registeredBuildDeps("cmarkSource").len == 0
    check registeredRuntimeDeps("cmarkSource").len == 0

  test "configures a shared library without the test suite":
    let cacheVars = configureCacheVars()
    for entry in CmarkCacheVars:
      check entry in cacheVars
    # The pre-0.31 spellings would only add a deprecation warning.
    check not cacheVars.anyIt(it.startsWith("CMARK_STATIC="))
    check not cacheVars.anyIt(it.startsWith("CMARK_SHARED="))
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "meson"]

  test "publishes the library and the command":
    let artifacts = registeredArtifacts("cmarkSource")
    check artifacts.mapIt(it.artifactName) == @["libCmark", "cmark"]
    check artifacts[0].kind == dakLibrary
    check artifacts[1].kind == dakExecutable
    for artifact in artifacts:
      check artifact.packageName == "cmarkSource"
