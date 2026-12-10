## Contract test for the from-source ``flacSource`` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "flacSource from-source recipe":

  test "fetch spec carries the upstream release tarball and its digest":
    let spec = registeredFetchSpec("flacSource")
    check spec.url ==
      "https://downloads.xiph.org/releases/flac/flac-1.5.0.tar.xz"
    check spec.hashHex ==
      "f2c1c76592a82ffff8413ba3c4a1299b6c7ab06c734dee03fd88630485c2b920"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the upstream tag and repository":
    let vs = registeredVersions("flacSource")
    check vs.len == 1
    check vs[0].version == "1.5.0"
    check vs[0].sourceRevision == "1.5.0"
    check vs[0].sourceRepository == "https://github.com/xiph/flac.git"

  test "the two tools and the library are registered":
    var names: seq[string]
    for a in registeredArtifacts("flacSource"):
      names.add(a.artifactName)
    check names.len == 3
    check "flac" in names
    check "metaflac" in names
    check "libFLAC" in names

  test "CMake builds shared libraries with Ogg FLAC and no docs or tests":
    check "BUILD_SHARED_LIBS=ON" in FlacCacheVars
    check "WITH_OGG=ON" in FlacCacheVars
    check "BUILD_DOCS=OFF" in FlacCacheVars
    check "BUILD_TESTING=OFF" in FlacCacheVars
    check "BUILD_CXXLIBS=ON" in FlacCacheVars

  test "Release keeps upstream's loop unrolling":
    check "CMAKE_BUILD_TYPE=Release" in FlacCacheVars
    check "CMAKE_C_FLAGS=-funroll-loops" in FlacCacheVars

  test "libraries install under lib, as in the catalog's other recipes":
    check "CMAKE_INSTALL_LIBDIR=lib" in FlacCacheVars

  test "libFLAC++ is built but not a separate artifact":
    check "BUILD_CXXLIBS=ON" in FlacCacheVars
    for a in registeredArtifacts("flacSource"):
      check a.artifactName != "libFLACxx"
