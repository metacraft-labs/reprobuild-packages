## Interface and graph-shape tests for the jansson source recipe.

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

proc findCmakeConfigureAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action
  raise newException(ValueError, "cmake configure action not found")

suite "janssonSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("janssonSource")
    check spec.url == JanssonSourceUrl
    check spec.url.startsWith(JanssonSourceRepository & "/releases/download/v")
    check spec.url.endsWith("/jansson-" & JanssonVersion & ".tar.gz")
    check spec.hashHex == JanssonSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("janssonSource")
    check versions.len == 1
    check versions[0].version == JanssonVersion
    check versions[0].sourceRevision == "v" & JanssonVersion
    check versions[0].sourceUrl == JanssonSourceUrl
    check versions[0].sourceRepository == JanssonSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("janssonSource") ==
      @JanssonNativeBuildDeps
    check registeredBuildDeps("janssonSource").len == 0
    check registeredRuntimeDeps("janssonSource").len == 0

  test "the shared option is registered and defaults to on":
    check JanssonSharedConfigKey in registeredConfigKeys()
    check janssonSharedRequested()
    check "JANSSON_BUILD_SHARED_LIBS=ON" in janssonCacheVars(true)
    check "JANSSON_BUILD_SHARED_LIBS=OFF" in janssonCacheVars(false)
    check janssonCacheVars(true).len == janssonCacheVars(false).len

  test "configures upstream's CMake project without docs, examples or tests":
    resetBuildActionRegistry()
    buildJanssonSourcePackage()
    let configure = findCmakeConfigureAction()
    let cacheVars = configure.argByName("cacheVars").encodedValues()
    for value in janssonCacheVars(true):
      check cacheVars.anyIt(it.endsWith(value))
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "publishes the library":
    let artifacts = registeredArtifacts("janssonSource")
    check artifacts.mapIt(it.artifactName) == @["libjansson"]
    check artifacts[0].packageName == "janssonSource"
    check artifacts[0].kind == dakLibrary
