## Contract tests for the kmahjongg source recipe: the pinned KDE Gear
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
  buildKmahjonggSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "kmahjonggSource source recipe":
  test "pins the KDE Gear 26.12.0 release tarball":
    let spec = registeredFetchSpec("kmahjonggSource")
    check spec.url == KmahjonggSourceUrl
    check spec.url.endsWith("/release-service/" & KmahjonggVersion & "/src/" &
      "kmahjongg-" & KmahjonggVersion & ".tar.xz")
    check spec.hashHex == KmahjonggSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("kmahjonggSource")
    check versions.len == 1
    check versions[0].version == KmahjonggVersion
    check versions[0].sourceRevision == "v" & KmahjonggVersion
    check versions[0].sourceUrl == KmahjonggSourceUrl
    check versions[0].sourceRepository == KmahjonggSourceRepository

  test "declares the toolchain and the packages CMake looks for":
    check registeredAuthoredNativeBuildDeps("kmahjonggSource") ==
      @KmahjonggNativeBuildDeps
    let deps = registeredBuildDeps("kmahjonggSource")
    for dep in KmahjonggBuildDeps:
      check dep in deps
    let runtimeDeps = registeredRuntimeDeps("kmahjonggSource")
    for dep in KmahjonggRuntimeDeps:
      check dep in runtimeDeps

  test "skips the handbook":
    let cacheVars = configureCacheVars()
    for option in KmahjonggCmakeOptions:
      check option in cacheVars
    check "BUILD_DOC=OFF" in cacheVars
    check "libkmahjongg >=26.12" in KmahjonggBuildDeps
    check "libkdegames >=26.12" in KmahjonggBuildDeps

  test "publishes the artifacts":
    let artifacts = registeredArtifacts("kmahjonggSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kmahjonggSource"
    check artifacts[0].artifactName == "kmahjongg"
    check artifacts[0].kind == dakExecutable
