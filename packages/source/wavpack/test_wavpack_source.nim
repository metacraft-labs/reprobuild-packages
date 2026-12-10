## Contract test for the `wavpackSource` recipe: the pinned release, its
## exports and the configurables over upstream's configure switches.

import std/[sequtils, unittest]

import repro_project_dsl

import ./repro

suite "wavpackSource recipe contract":
  test "pins the upstream 5.9.0 release tarball":
    let versions = registeredVersions("wavpackSource")
    check versions.len == 1
    check versions[0].version == WavpackVersion
    check versions[0].sourceRevision == "5.9.0"
    check versions[0].sourceUrl == WavpackSourceUrl

    let fetch = registeredFetchSpec("wavpackSource")
    check fetch.kind == dfkTarball
    check fetch.url == "https://www.wavpack.com/wavpack-5.9.0.tar.xz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "b5291bc4e6d69ebbd3da3800c5bf4a70f19bb92679b23e09b3b612c1e648d1ff"
    check fetch.extractStrip == 1

  test "exports libwavpack and the four commands":
    let names = registeredArtifacts("wavpackSource").mapIt(it.artifactName)
    check names.len == 5
    for name in ["libwavpack", "wavpack", "wvunpack", "wvgain", "wvtag"]:
      check name in names

  test "the configurables default to upstream's defaults":
    for key in [WavpackLegacyConfigKey, WavpackDsdConfigKey,
                WavpackAssemblyConfigKey, WavpackThreadsConfigKey]:
      check key in registeredConfigKeys()
    check not wavpackLegacyRequested()
    check wavpackDsdRequested()
    check wavpackAssemblyRequested()
    check wavpackThreadsRequested()
    let opts = wavpackConfigureOptions()
    for flag in ["--disable-legacy", "--enable-dsd", "--enable-asm",
                 "--enable-threads", "--disable-static"]:
      check flag in opts

  test "each option renders its own switch":
    check "--enable-legacy" in wavpackConfigureOptions(legacy = true)
    check "--disable-dsd" in wavpackConfigureOptions(dsd = false)
    check "--disable-asm" in wavpackConfigureOptions(assembly = false)
    check "--disable-threads" in wavpackConfigureOptions(threads = false)
