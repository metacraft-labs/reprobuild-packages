## Contract test for the from-source ``opusfileSource`` recipe.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

suite "opusfileSource from-source recipe":

  test "fetch spec carries the upstream release tarball and its digest":
    let spec = registeredFetchSpec("opusfileSource")
    check spec.url ==
      "https://downloads.xiph.org/releases/opus/opusfile-0.12.tar.gz"
    check spec.hashHex ==
      "118d8601c12dd6a44f52423e68ca9083cc9f2bfe72da7a8c1acb22a80ae3550b"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the upstream tag and repository":
    let vs = registeredVersions("opusfileSource")
    check vs.len == 1
    check vs[0].version == "0.12"
    check vs[0].sourceRevision == "v0.12"
    check vs[0].sourceRepository == "https://gitlab.xiph.org/xiph/opusfile.git"

  test "both libraries are registered":
    var names: seq[string]
    for a in registeredArtifacts("opusfileSource"):
      names.add(a.artifactName)
    check names.len == 2
    check "libOpusfile" in names
    check "libOpusurl" in names

  test "http is a configurable, on by default":
    check OpusfileHttpConfigKey in registeredConfigKeys()
    check readConfigurable[bool](OpusfileHttpConfigKey) == true
    check "--disable-http" notin opusfileConfigureOptions()
    check "--disable-http" in opusfileConfigureOptions(http = false)
    check "--disable-examples" in opusfileConfigureOptions()

  test "the allocation-failure fix adds both checks and verifies them":
    check OpusfileAllocationFix.count("a\\") == 2
    check OpusfileAllocationFix.count(
      "if(OP_UNLIKELY(buffer==NULL))return OP_EFAULT;") == 2
    check OpusfileAllocationFix.endsWith("\" = 2")
