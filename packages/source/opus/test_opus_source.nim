## Contract test for the from-source ``opusSource`` recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "opusSource from-source recipe":

  test "fetch spec carries the upstream release tarball and its digest":
    let spec = registeredFetchSpec("opusSource")
    check spec.url ==
      "https://downloads.xiph.org/releases/opus/opus-1.6.1.tar.gz"
    check spec.hashHex ==
      "6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the upstream tag and repository":
    let vs = registeredVersions("opusSource")
    check vs.len == 1
    check vs[0].version == "1.6.1"
    check vs[0].sourceRevision == "v1.6.1"
    check vs[0].sourceRepository == "https://gitlab.xiph.org/xiph/opus.git"

  test "the library artifact is registered":
    var names: seq[string]
    for a in registeredArtifacts("opusSource"):
      names.add(a.artifactName)
    check names == @["libOpus"]

  test "the configurables are registered with the nixpkgs defaults":
    let keys = registeredConfigKeys()
    check OpusFixedPointConfigKey in keys
    check OpusCustomModesConfigKey in keys
    check OpusIntrinsicsConfigKey in keys
    check readConfigurable[bool](OpusFixedPointConfigKey) == false
    check readConfigurable[bool](OpusCustomModesConfigKey) == true
    check readConfigurable[bool](OpusIntrinsicsConfigKey) == true

  test "the default configure line builds float Opus with custom modes":
    let opts = opusConfigureOptions()
    check "--enable-custom-modes" in opts
    check "--enable-fixed-point" notin opts
    check "--disable-intrinsics" notin opts
    check "--disable-doc" in opts
    check "--disable-extra-programs" in opts

  test "each configurable maps onto its configure flag":
    check "--enable-fixed-point" in opusConfigureOptions(fixedPoint = true)
    check "--enable-custom-modes" notin opusConfigureOptions(customModes = false)
    let plain = opusConfigureOptions(intrinsics = false)
    check "--disable-intrinsics" in plain
    check "--disable-rtcd" in plain
