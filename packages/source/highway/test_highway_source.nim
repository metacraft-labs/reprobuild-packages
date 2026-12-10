## Contract tests for the Highway source recipe and its canonical interface.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/highway/repro" as highwayInterface

suite "highwaySource source recipe":
  test "the canonical interface names the core and contrib libraries":
    discard highwayInterface.highway
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "highway":
        found = true
        check pkg.libraries.len == 2
        for lib in pkg.libraries:
          check lib.kind == lkShared
        check pkg.executables.len == 0
    check found

  test "pins the upstream release asset":
    let spec = registeredFetchSpec("highwaySource")
    check spec.url == HighwaySourceUrl
    check spec.url.startsWith(
      "https://github.com/google/highway/releases/download/")
    check spec.url.endsWith("/highway-" & HighwayVersion & ".tar.gz")
    check spec.hashHex == HighwaySourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("highwaySource")
    check versions.len == 1
    check versions[0].version == HighwayVersion
    check versions[0].sourceRevision == HighwayVersion

  test "declares the CMake toolchain and no library dependencies":
    check registeredAuthoredNativeBuildDeps("highwaySource") ==
      @HighwayNativeBuildDeps
    check registeredBuildDeps("highwaySource").len == 0
    check registeredRuntimeDeps("highwaySource").len == 0

  test "default options: shared, contrib, no examples, no tests":
    let vars = highwayCacheVars(true, true, false)
    for v in ["BUILD_SHARED_LIBS=ON", "HWY_ENABLE_CONTRIB=ON",
              "HWY_ENABLE_EXAMPLES=OFF", "HWY_ENABLE_TESTS=OFF",
              "HWY_SYSTEM_GTEST=ON", "CMAKE_BUILD_TYPE=Release",
              "CMAKE_INSTALL_LIBDIR=lib"]:
      check v in vars
    check "BUILD_SHARED_LIBS=OFF" in highwayCacheVars(false, true, false)
    check "HWY_ENABLE_CONTRIB=OFF" in highwayCacheVars(true, false, false)

  test "lowers to a CMake build":
    resetBuildActionRegistry()
    buildHighwaySourcePackage()
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "exports both libraries":
    var names: seq[string]
    for a in registeredArtifacts("highwaySource"):
      names.add(a.artifactName)
    check names.len == 2
    check "libhwy" in names
    check "libhwy_contrib" in names

  test "declares its build options with their defaults":
    check readConfigurable[bool]("package.highwaySource.sharedLibs") == true
    check readConfigurable[bool]("package.highwaySource.contrib") == true
    check readConfigurable[bool]("package.highwaySource.examples") == false
