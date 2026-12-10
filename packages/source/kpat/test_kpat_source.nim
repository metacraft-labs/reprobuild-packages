## Contract tests for the kpat source recipe: the pinned KDE Gear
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
  buildKpatSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "kpatSource source recipe":
  test "pins the KDE Gear 26.12.0 release tarball":
    let spec = registeredFetchSpec("kpatSource")
    check spec.url == KpatSourceUrl
    check spec.url.endsWith("/release-service/" & KpatVersion & "/src/" &
      "kpat-" & KpatVersion & ".tar.xz")
    check spec.hashHex == KpatSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("kpatSource")
    check versions.len == 1
    check versions[0].version == KpatVersion
    check versions[0].sourceRevision == "v" & KpatVersion
    check versions[0].sourceUrl == KpatSourceUrl
    check versions[0].sourceRepository == KpatSourceRepository

  test "declares the toolchain and the packages CMake looks for":
    check registeredAuthoredNativeBuildDeps("kpatSource") ==
      @KpatNativeBuildDeps
    let deps = registeredBuildDeps("kpatSource")
    for dep in KpatBuildDeps:
      check dep in deps
    let runtimeDeps = registeredRuntimeDeps("kpatSource")
    for dep in KpatRuntimeDeps:
      check dep in runtimeDeps

  test "links both solvers and skips the handbook":
    let cacheVars = configureCacheVars()
    for option in KpatCmakeOptions:
      check option in cacheVars
    check "WITH_BH_SOLVER=ON" in cacheVars
    check "BUILD_DOC=OFF" in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON" in cacheVars
    check "freecell-solver >=6.0" in KpatBuildDeps
    check "black-hole-solver >=1.0" in KpatBuildDeps
    check "libkdegames >=26.12" in KpatBuildDeps
    check "shared-mime-info" in KpatNativeBuildDeps
    check "pkg-config" in KpatNativeBuildDeps

  test "publishes the artifacts":
    let artifacts = registeredArtifacts("kpatSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "kpatSource"
    check artifacts[0].artifactName == "kpat"
    check artifacts[0].kind == dakExecutable
