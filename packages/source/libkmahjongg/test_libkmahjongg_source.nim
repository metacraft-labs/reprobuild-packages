## Contract tests for the libkmahjongg source recipe: the pinned KDE Gear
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
  buildLibkmahjonggSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "no cmake configure action")

suite "libkmahjonggSource source recipe":
  test "pins the KDE Gear 26.12.0 release tarball":
    let spec = registeredFetchSpec("libkmahjonggSource")
    check spec.url == LibkmahjonggSourceUrl
    check spec.url.endsWith("/release-service/" & LibkmahjonggVersion &
      "/src/libkmahjongg-" & LibkmahjonggVersion & ".tar.xz")
    check spec.hashHex == LibkmahjonggSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("libkmahjonggSource")
    check versions.len == 1
    check versions[0].version == LibkmahjonggVersion
    check versions[0].sourceRevision == "v" & LibkmahjonggVersion
    check versions[0].sourceUrl == LibkmahjonggSourceUrl
    check versions[0].sourceRepository == LibkmahjonggSourceRepository

  test "declares the toolchain and the packages CMake looks for":
    check registeredAuthoredNativeBuildDeps("libkmahjonggSource") ==
      @LibkmahjonggNativeBuildDeps
    let deps = registeredBuildDeps("libkmahjonggSource")
    for dep in LibkmahjonggBuildDeps:
      check dep in deps
    let runtimeDeps = registeredRuntimeDeps("libkmahjonggSource")
    for dep in LibkmahjonggRuntimeDeps:
      check dep in runtimeDeps

  test "compresses SVGZ with gzip whatever the build machine has":
    let cacheVars = configureCacheVars()
    for option in LibkmahjonggCmakeOptions:
      check option in cacheVars
    check "BUILD_SVG_CHECKS=OFF" in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON" in cacheVars
    check "CMAKE_DISABLE_FIND_PACKAGE_svgcleaner=ON" in cacheVars
    check "gzip" in LibkmahjonggNativeBuildDeps

  test "builds with extra-cmake-modules 6.10, without the QDoc API docs":
    check LibkmahjonggSrcPatches.len == 2
    check LibkmahjonggSrcPatches[0] == "sed -i " &
      "'s/^include(ECMGenerateQDoc)$/include(ECMGenerateQDoc OPTIONAL)/' " &
      "src/CMakeLists.txt"
    check LibkmahjonggSrcPatches[1] == "sed -i " &
      "'s/^ecm_generate_qdoc(KMahjongglib libkmahjongg.qdocconf)$/" &
      "if(COMMAND ecm_generate_qdoc)\\n" &
      "    ecm_generate_qdoc(KMahjongglib libkmahjongg.qdocconf)\\n" &
      "endif()/' src/src/CMakeLists.txt"

  test "publishes the artifacts":
    let artifacts = registeredArtifacts("libkmahjonggSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "libkmahjonggSource"
    check artifacts[0].artifactName == "libKMahjongg6"
    check artifacts[0].kind == dakLibrary
