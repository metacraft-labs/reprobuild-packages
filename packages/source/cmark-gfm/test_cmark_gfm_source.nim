## Interface and graph-shape tests for the cmark-gfm source recipe.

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
  buildCmarkGfmSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "cmake configure action not found")

suite "cmarkGfmSource source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("cmarkGfmSource")
    check spec.url == CmarkGfmSourceUrl
    check spec.url == "https://github.com/github/cmark-gfm/archive/refs/" &
      "tags/0.29.0.gfm.14.tar.gz"
    check spec.hashHex == CmarkGfmSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("cmarkGfmSource")
    check versions.len == 1
    check versions[0].version == CmarkGfmVersion
    check versions[0].sourceRevision == CmarkGfmVersion
    check versions[0].sourceUrl == CmarkGfmSourceUrl
    check versions[0].sourceRepository == CmarkGfmSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("cmarkGfmSource") ==
      @CmarkGfmNativeBuildDeps
    check registeredBuildDeps("cmarkGfmSource").len == 0
    check registeredRuntimeDeps("cmarkGfmSource").len == 0

  test "configures both libraries without the test suite or fuzzers":
    let cacheVars = configureCacheVars()
    for entry in CmarkGfmCacheVars:
      check entry in cacheVars
    check "CMARK_TESTS=OFF" in cacheVars
    check not cacheVars.anyIt(it.startsWith("CMARK_LIB_FUZZER=ON"))
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "meson"]

  test "publishes both libraries and the command":
    let artifacts = registeredArtifacts("cmarkGfmSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libCmarkGfm", "libCmarkGfmExtensions", "cmark-gfm"]
    check artifacts[0].kind == dakLibrary
    check artifacts[1].kind == dakLibrary
    check artifacts[2].kind == dakExecutable
    for artifact in artifacts:
      check artifact.packageName == "cmarkGfmSource"
