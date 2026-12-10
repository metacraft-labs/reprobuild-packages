## Contract tests for the libjxl source recipe and its canonical interface.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/libjxl/repro" as libjxlInterface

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
  ## The cache entries of the cmake configure action the recipe emits.
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action.argByName("cacheVars").encodedValues()
  raise newException(ValueError, "cmake configure action not found")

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

  test "the shared option maps to BUILD_SHARED_LIBS only":
    # JPEGXL_STATIC builds fully static binaries and accepts only `.a`
    # brotli, highway and lcms2, which the catalog does not install.
    check "BUILD_SHARED_LIBS=ON" in libjxlCacheVars(true)
    check "BUILD_SHARED_LIBS=OFF" in libjxlCacheVars(false)
    for shared in [true, false]:
      for v in libjxlCacheVars(shared):
        check not v.startsWith("JPEGXL_STATIC=")

  test "configures CMake with the default options":
    resetBuildActionRegistry()
    buildLibjxlSourcePackage()
    let vars = configureCacheVars()
    for v in [
        "BUILD_SHARED_LIBS=ON", "JPEGXL_FORCE_SYSTEM_BROTLI=ON",
        "JPEGXL_FORCE_SYSTEM_HWY=ON", "JPEGXL_FORCE_SYSTEM_LCMS2=ON",
        "JPEGXL_ENABLE_SKCMS=OFF", "JPEGXL_ENABLE_SJPEG=OFF",
        "JPEGXL_ENABLE_TOOLS=OFF", "BUILD_TESTING=OFF",
        "JPEGXL_VERSION=0.13.0", "CMAKE_BUILD_TYPE=Release",
        "CMAKE_INSTALL_LIBDIR=lib"]:
      check v in vars
    for v in vars:
      check not v.startsWith("JPEGXL_STATIC=")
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
