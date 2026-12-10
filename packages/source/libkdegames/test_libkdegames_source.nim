## Contract tests for the libkdegames source recipe: the pinned KDE Gear
## release, the declared dependency interface, the CMake configuration and
## the artifacts.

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
  buildLibkdegamesSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "libkdegamesSource source recipe":
  test "pins the KDE Gear 26.12.0 release tarball":
    let spec = registeredFetchSpec("libkdegamesSource")
    check spec.url == LibkdegamesSourceUrl
    check spec.url.endsWith("/release-service/" & LibkdegamesVersion & "/src/" &
      "libkdegames-" & LibkdegamesVersion & ".tar.xz")
    check spec.hashHex == LibkdegamesSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libkdegamesSource")
    check versions.len == 1
    check versions[0].version == LibkdegamesVersion
    check versions[0].sourceRevision == "v" & LibkdegamesVersion
    check versions[0].sourceUrl == LibkdegamesSourceUrl
    check versions[0].sourceRepository == LibkdegamesSourceRepository

  test "declares the toolchain and the packages CMake looks for":
    check registeredAuthoredNativeBuildDeps("libkdegamesSource") ==
      @LibkdegamesNativeBuildDeps
    let deps = registeredBuildDeps("libkdegamesSource")
    for dep in LibkdegamesBuildDeps:
      check dep in deps
    let runtimeDeps = registeredRuntimeDeps("libkdegamesSource")
    for dep in LibkdegamesRuntimeDeps:
      check dep in runtimeDeps

  test "compresses SVGZ with gzip whatever the build machine has":
    let cacheVars = configureCacheVars()
    for option in LibkdegamesCmakeOptions:
      check option in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON" in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_svgcleaner=ON" in cacheVars
    check "gzip" in LibkdegamesNativeBuildDeps
    check "openal-soft" in LibkdegamesBuildDeps
    check "libsndfile >=1.0.21" in LibkdegamesBuildDeps
    check "kdnssd >=6.0" in LibkdegamesBuildDeps

  test "publishes the artifacts":
    let artifacts = registeredArtifacts("libkdegamesSource")
    check artifacts.len == 2
    check artifacts.allIt(it.packageName == "libkdegamesSource" and
      it.kind == dakLibrary)
    check artifacts.anyIt(it.artifactName == "libKDEGames6")
    check artifacts.anyIt(it.artifactName == "libKDEGames6Private")
