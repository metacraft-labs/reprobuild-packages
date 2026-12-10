## Contract tests for the libavif source recipe and its canonical interface.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/libavif/repro" as libavifInterface

suite "libavifSource source recipe":
  test "the canonical interface names the library":
    discard libavifInterface.libavif
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "libavif":
        found = true
        check pkg.libraries.len == 1
        check pkg.libraries[0].name == "libavif"
        check pkg.libraries[0].kind == lkShared
        check pkg.executables.len == 0
    check found

  test "pins the v1.4.2 tag archive":
    let spec = registeredFetchSpec("libavifSource")
    check spec.url == LibavifSourceUrl
    check spec.url.endsWith("/refs/tags/v" & LibavifVersion & ".tar.gz")
    check spec.hashHex == LibavifSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("libavifSource")
    check versions.len == 1
    check versions[0].version == LibavifVersion
    check versions[0].sourceRevision == "v" & LibavifVersion

  test "decodes through the catalog's dav1d":
    check registeredAuthoredNativeBuildDeps("libavifSource") ==
      @LibavifNativeBuildDeps
    check registeredBuildDeps("libavifSource") == @LibavifBuildDeps
    check registeredRuntimeDeps("libavifSource") == @LibavifBuildDeps

  test "dav1d is selected with SYSTEM, and nothing is downloaded":
    # libavif >= 1.2 treats AVIF_CODEC_DAV1D=ON as off.
    check "AVIF_CODEC_DAV1D=SYSTEM" in LibavifCacheVars
    check "AVIF_CODEC_DAV1D=ON" notin LibavifCacheVars
    check "FETCHCONTENT_FULLY_DISCONNECTED=ON" in LibavifCacheVars
    for v in LibavifCacheVars:
      check not v.endsWith("=LOCAL")
    check "AVIF_LIBYUV=OFF" in LibavifCacheVars
    check "AVIF_BUILD_APPS=OFF" in LibavifCacheVars

  test "lowers to a CMake build":
    resetBuildActionRegistry()
    buildLibavifSourcePackage()
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "autotools"]

  test "exports the library":
    let artifacts = registeredArtifacts("libavifSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "libavif"
