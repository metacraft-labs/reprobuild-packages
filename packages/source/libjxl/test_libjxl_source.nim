## Contract tests for the libjxl source recipe and its canonical interface.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/libjxl/repro" as libjxlInterface

suite "libjxlSource source recipe":
  test "the canonical interface names the three libraries":
    discard libjxlInterface.libjxl
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "libjxl":
        found = true
        check pkg.libraries.len == 3
        for lib in pkg.libraries:
          check lib.kind == lkShared
        check pkg.executables.len == 0
    check found

  test "pins the v0.13.0 tag archive":
    let spec = registeredFetchSpec("libjxlSource")
    check spec.url == LibjxlSourceUrl
    check spec.url.endsWith("/refs/tags/v" & LibjxlVersion & ".tar.gz")
    check spec.hashHex == LibjxlSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("libjxlSource")
    check versions.len == 1
    check versions[0].version == LibjxlVersion
    check versions[0].sourceRevision == "v" & LibjxlVersion

  test "builds against the catalog's highway, brotli and lcms2":
    check registeredAuthoredNativeBuildDeps("libjxlSource") ==
      @LibjxlNativeBuildDeps
    check registeredBuildDeps("libjxlSource") == @LibjxlBuildDeps
    check registeredRuntimeDeps("libjxlSource") == @LibjxlBuildDeps

  test "never reaches for a vendored submodule":
    let vars = libjxlCacheVars(true)
    for v in ["JPEGXL_FORCE_SYSTEM_BROTLI=ON", "JPEGXL_FORCE_SYSTEM_HWY=ON",
              "JPEGXL_FORCE_SYSTEM_LCMS2=ON", "JPEGXL_ENABLE_SKCMS=OFF",
              "JPEGXL_ENABLE_SJPEG=OFF", "BUILD_TESTING=OFF",
              "JPEGXL_BUNDLE_LIBPNG=OFF", "JPEGXL_ENABLE_TOOLS=OFF",
              "JPEGXL_ENABLE_OPENEXR=OFF", "JPEGXL_VERSION=" & LibjxlVersion]:
      check v in vars

  test "the shared option maps to BUILD_SHARED_LIBS and JPEGXL_STATIC":
    check "BUILD_SHARED_LIBS=ON" in libjxlCacheVars(true)
    check "JPEGXL_STATIC=OFF" in libjxlCacheVars(true)
    check "BUILD_SHARED_LIBS=OFF" in libjxlCacheVars(false)
    check "JPEGXL_STATIC=ON" in libjxlCacheVars(false)

  test "lowers to a CMake build":
    resetBuildActionRegistry()
    buildLibjxlSourcePackage()
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "exports the three libraries":
    var names: seq[string]
    for a in registeredArtifacts("libjxlSource"):
      names.add(a.artifactName)
    check names.len == 3
    for name in ["libjxl", "libjxl_threads", "libjxl_cms"]:
      check name in names

  test "declares its build options with their defaults":
    check readConfigurable[bool]("package.libjxlSource.sharedLibs") == true
