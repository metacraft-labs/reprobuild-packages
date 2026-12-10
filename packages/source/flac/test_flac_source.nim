## Contract test for the from-source ``flacSource`` recipe.

import std/[strutils, unittest]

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

  test "configure keeps the version out of git and skips documentation":
    check "--disable-version-from-git" in FlacConfigureOptions
    check "--disable-doxygen-docs" in FlacConfigureOptions
    check "--disable-ogg" notin FlacConfigureOptions

  test "a build without Ogg FLAC support is refused":
    check FlacRequireOgg.contains("FLAC__HAS_OGG 1")
    check FlacRequireOgg.contains("config.h")
