## Contract test for the from-source ``libopusencSource`` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "libopusencSource from-source recipe":

  test "fetch spec carries the upstream release tarball and its digest":
    let spec = registeredFetchSpec("libopusencSource")
    check spec.url ==
      "https://downloads.xiph.org/releases/opus/libopusenc-0.3.tar.gz"
    check spec.hashHex ==
      "f616d3aff9b2034547894ccb8ab56c36cf1a4acb0d922c5d7119f97bbe58642c"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the upstream tag and repository":
    let vs = registeredVersions("libopusencSource")
    check vs.len == 1
    check vs[0].version == "0.3"
    check vs[0].sourceRevision == "v0.3"
    check vs[0].sourceRepository ==
      "https://gitlab.xiph.org/xiph/libopusenc.git"

  test "the library artifact is registered":
    var names: seq[string]
    for a in registeredArtifacts("libopusencSource"):
      names.add(a.artifactName)
    check names == @["libOpusenc"]

  test "configure builds only the shared library":
    check "--disable-static" in LibopusencConfigureOptions
    check "--disable-examples" in LibopusencConfigureOptions
