## Contract test for the `lameSource` recipe: the pinned release, its
## exports, the libmpg123 decoder dependency and the Nixpkgs-style options.

import std/[sequtils, unittest]

import repro_project_dsl

import ./repro

suite "lameSource recipe contract":
  test "pins the upstream 4.1 release tarball":
    let versions = registeredVersions("lameSource")
    check versions.len == 1
    check versions[0].version == LameVersion
    check versions[0].sourceRevision == "4.1"
    check versions[0].sourceUrl == LameSourceUrl

    let fetch = registeredFetchSpec("lameSource")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://downloads.sourceforge.net/project/lame/lame/4.1/lame-4.1.tar.gz"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11"
    check fetch.extractStrip == 1

  test "exports libmp3lame and the lame command":
    let names = registeredArtifacts("lameSource").mapIt(it.artifactName)
    check names.len == 2
    check "libmp3lame" in names
    check "lame" in names

  test "the configurables default to the Nixpkgs choices":
    for key in [LameDecoderConfigKey, LameMp3rtpConfigKey,
                LameAnalyzerHooksConfigKey]:
      check key in registeredConfigKeys()
    check lameDecoderRequested()
    check not lameMp3rtpRequested()
    check lameAnalyzerHooksRequested()
    let opts = lameConfigureOptions()
    check "--enable-decoder" in opts
    check "--disable-mp3rtp" in opts
    check "--enable-analyzer-hooks" in opts
    check "--enable-frontend" in opts
    check "--with-fileio=lame" in opts

  test "each option renders its own switch":
    check "--disable-decoder" in lameConfigureOptions(decoder = false)
    check "--enable-mp3rtp" in lameConfigureOptions(mp3rtp = true)
    check "--disable-analyzer-hooks" in
      lameConfigureOptions(analyzerHooks = false)

  test "no option of the removed NASM path is passed":
    check not lameConfigureOptions().anyIt(it == "--enable-nasm")
