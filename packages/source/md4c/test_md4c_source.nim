## Interface and graph-shape tests for the md4c source recipe.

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
  buildMd4cSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "cmake configure action not found")

suite "md4cSource source recipe":
  test "pins the upstream release archive":
    let spec = registeredFetchSpec("md4cSource")
    check spec.url == Md4cSourceUrl
    check spec.url ==
      "https://github.com/mity/md4c/archive/refs/tags/v0.6.0.tar.gz"
    check spec.hashHex == Md4cSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("md4cSource")
    check versions.len == 1
    check versions[0].version == Md4cVersion
    check versions[0].sourceRevision == "v" & Md4cVersion
    check versions[0].sourceUrl == Md4cSourceUrl
    check versions[0].sourceRepository == Md4cSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("md4cSource") ==
      @Md4cNativeBuildDeps
    check registeredBuildDeps("md4cSource").len == 0
    check registeredRuntimeDeps("md4cSource").len == 0

  test "configures the shared libraries, the renderer and md2html":
    let cacheVars = configureCacheVars()
    for entry in Md4cCacheVars:
      check entry in cacheVars
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "meson"]

  test "publishes both libraries and the command":
    let artifacts = registeredArtifacts("md4cSource")
    check artifacts.mapIt(it.artifactName) ==
      @["libMd4c", "libMd4cHtml", "md2html"]
    check artifacts[0].kind == dakLibrary
    check artifacts[1].kind == dakLibrary
    check artifacts[2].kind == dakExecutable
    for artifact in artifacts:
      check artifact.packageName == "md4cSource"
