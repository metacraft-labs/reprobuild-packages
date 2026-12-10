## Contract tests for the zopfli source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "zopfliSource source recipe":
  test "pins the tag archive's bytes and keeps the tag as the source":
    let spec = registeredFetchSpec("zopfliSource")
    check spec.url == ZopfliSourceUrl
    check spec.url.endsWith("/zopfli_" & ZopfliVersion & ".orig.tar.gz")
    check spec.hashHex == ZopfliSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("zopfliSource")
    check versions.len == 1
    check versions[0].version == ZopfliVersion
    check versions[0].sourceRevision == "zopfli-" & ZopfliVersion
    check versions[0].sourceUrl == ZopfliTagArchiveUrl
    check versions[0].sourceUrl.startsWith(
      ZopfliSourceRepository & "/archive/refs/tags/")

  test "builds shared libraries by default, as nixpkgs does":
    check ZopfliSharedDefault
    check "BUILD_SHARED_LIBS=ON" in zopfliCacheVars()
    check "BUILD_SHARED_LIBS=OFF" in zopfliCacheVars(shared = false)

  test "carries the nixpkgs cache entries and the CMake 4 floor":
    for shared in [true, false]:
      let vars = zopfliCacheVars(shared)
      check "CMAKE_BUILD_TYPE=Release" in vars
      check "CMAKE_BUILD_WITH_INSTALL_RPATH=ON" in vars
      check "CMAKE_POLICY_VERSION_MINIMUM=3.10" in vars
      check vars.countIt(it.startsWith("BUILD_SHARED_LIBS=")) == 1

  test "declares the CMake toolchain":
    let deps = registeredNativeBuildDeps("zopfliSource")
    for tool in ["cmake >=3.16", "ninja >=1.10", "gcc >=11", "patchelf"]:
      check tool in deps
    check registeredBuildDeps("zopfliSource").len == 0

  test "publishes both commands and both libraries":
    let artifacts = registeredArtifacts("zopfliSource")
    check artifacts.mapIt(it.artifactName) ==
      @["zopfli", "zopflipng", "libzopfli", "libzopflipng"]
    for artifact in artifacts:
      check artifact.packageName == "zopfliSource"
      if artifact.artifactName.startsWith("lib"):
        check artifact.kind == dakLibrary
      else:
        check artifact.kind == dakExecutable
