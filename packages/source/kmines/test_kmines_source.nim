## Contract tests for the kmines source recipe: the pinned KDE Gear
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
  buildKminesSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "kminesSource source recipe":
  test "pins the KDE Gear 26.12.0 release tarball":
    let spec = registeredFetchSpec("kminesSource")
    check spec.url == KminesSourceUrl
    check spec.url.endsWith("/release-service/" & KminesVersion & "/src/" &
      "kmines-" & KminesVersion & ".tar.xz")
    check spec.hashHex == KminesSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("kminesSource")
    check versions.len == 1
    check versions[0].version == KminesVersion
    check versions[0].sourceRevision == "v" & KminesVersion
    check versions[0].sourceUrl == KminesSourceUrl
    check versions[0].sourceRepository == KminesSourceRepository

  test "declares the toolchain and the packages CMake looks for":
    check registeredAuthoredNativeBuildDeps("kminesSource") ==
      @KminesNativeBuildDeps
    let deps = registeredBuildDeps("kminesSource")
    for dep in KminesBuildDeps:
      check dep in deps
    let runtimeDeps = registeredRuntimeDeps("kminesSource")
    for dep in KminesRuntimeDeps:
      check dep in runtimeDeps

  test "builds without KDocTools or 7-Zip":
    let cacheVars = configureCacheVars()
    for option in KminesCmakeOptions:
      check option in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_KF6DocTools=ON" in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON" in cacheVars
    check "libkdegames >=26.12" in KminesBuildDeps

  test "publishes the artifacts":
    let artifacts = registeredArtifacts("kminesSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kminesSource"
    check artifacts[0].artifactName == "kmines"
    check artifacts[0].kind == dakExecutable
