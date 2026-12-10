## Contract tests for the brotli source recipe and its canonical interface.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/brotli/repro" as brotliInterface

suite "brotliSource source recipe":
  test "the canonical interface names the three libraries and the CLI":
    discard brotliInterface.brotli
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "brotli":
        found = true
        check pkg.libraries.len == 3
        for lib in pkg.libraries:
          check lib.kind == lkShared
        check pkg.executables.len == 1
    check found

  test "pins the v1.2.1 tag archive":
    let spec = registeredFetchSpec("brotliSource")
    check spec.url == BrotliSourceUrl
    check spec.url.endsWith("/refs/tags/v" & BrotliVersion & ".tar.gz")
    check spec.hashHex == BrotliSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("brotliSource")
    check versions.len == 1
    check versions[0].version == BrotliVersion
    check versions[0].sourceRevision == "v" & BrotliVersion
    check versions[0].sourceRepository == BrotliSourceRepository

  test "declares the CMake toolchain and no library dependencies":
    check registeredAuthoredNativeBuildDeps("brotliSource") ==
      @BrotliNativeBuildDeps
    check registeredBuildDeps("brotliSource").len == 0
    check registeredRuntimeDeps("brotliSource").len == 0

  test "default options: shared libraries, the CLI, upstream tests off":
    let vars = brotliCacheVars(true, true)
    check "BUILD_SHARED_LIBS=ON" in vars
    check "BROTLI_BUILD_TOOLS=ON" in vars
    check "BROTLI_DISABLE_TESTS=ON" in vars
    check "CMAKE_BUILD_TYPE=Release" in vars
    check "BUILD_SHARED_LIBS=OFF" in brotliCacheVars(false, true)
    check "BROTLI_BUILD_TOOLS=OFF" in brotliCacheVars(true, false)

  test "lowers to a CMake build":
    resetBuildActionRegistry()
    buildBrotliSourcePackage()
    var sawCmake = false
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]
      if action.call.packageName == "cmake" or
          action.id.contains("cmake"):
        sawCmake = true
    check sawCmake

  test "exports the three libraries and the CLI":
    let artifacts = registeredArtifacts("brotliSource")
    var names: seq[string]
    for a in artifacts:
      names.add(a.artifactName)
    check names.len == 4
    for name in ["libbrotlicommon", "libbrotlidec", "libbrotlienc", "brotli"]:
      check name in names

  test "declares its build options with their defaults":
    check readConfigurable[bool]("package.brotliSource.sharedLibs") == true
    check readConfigurable[bool]("package.brotliSource.withTools") == true
