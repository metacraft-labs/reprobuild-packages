## Contract test for the from-source ``opusToolsSource`` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "opusToolsSource from-source recipe":

  test "fetch spec carries the upstream release tarball and its digest":
    let spec = registeredFetchSpec("opusToolsSource")
    check spec.url ==
      "https://downloads.xiph.org/releases/opus/opus-tools-0.2.tar.gz"
    check spec.hashHex ==
      "b4e56cb00d3e509acfba9a9b627ffd8273b876b4e2408642259f6da28fa0ff86"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "versions block records the upstream tag and repository":
    let vs = registeredVersions("opusToolsSource")
    check vs.len == 1
    check vs[0].version == "0.2"
    check vs[0].sourceRevision == "v0.2"
    check vs[0].sourceRepository ==
      "https://gitlab.xiph.org/xiph/opus-tools.git"

  test "the three installed tools are registered":
    var names: seq[string]
    for a in registeredArtifacts("opusToolsSource"):
      names.add(a.artifactName)
    check names.len == 3
    check "opusenc" in names
    check "opusdec" in names
    check "opusinfo" in names

  test "flac is a configurable, on by default":
    check OpusToolsFlacConfigKey in registeredConfigKeys()
    check readConfigurable[bool](OpusToolsFlacConfigKey) == true
    check "--without-flac" notin opusToolsConfigureOptions()
    check "--without-flac" in opusToolsConfigureOptions(flac = false)

  test "sndio is never linked from the build environment":
    check OpusToolsNoSndio == "ac_cv_lib_sndio_sio_open=no"
    check OpusToolsNoSndio in opusToolsConfigureOptions()
    check OpusToolsNoSndio in opusToolsConfigureOptions(flac = false)
    check "--enable-sse" notin opusToolsConfigureOptions()
