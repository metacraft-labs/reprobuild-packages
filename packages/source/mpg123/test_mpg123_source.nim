## Contract test for the `mpg123Source` recipe: the pinned release, its
## exported libraries and programs, and the audio-module configurables.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "mpg123Source recipe contract":
  test "pins the upstream 1.34.1 release tarball":
    let versions = registeredVersions("mpg123Source")
    check versions.len == 1
    check versions[0].version == Mpg123Version
    check versions[0].sourceRevision == "1.34.1"
    check versions[0].sourceUrl == Mpg123SourceUrl

    let fetch = registeredFetchSpec("mpg123Source")
    check fetch.kind == dfkTarball
    check fetch.url ==
      "https://www.mpg123.de/download/mpg123-1.34.1.tar.bz2"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "e96ff1978a60511fa2e23c06bcd056d81f57e2a11de7d3dcbbaca71975fcb0ad"
    check fetch.extractStrip == 1

  test "exports the three libraries and the two players":
    let names = registeredArtifacts("mpg123Source").mapIt(it.artifactName)
    check names.len == 5
    for name in ["libmpg123", "libout123", "libsyn123", "mpg123", "out123"]:
      check name in names

  test "the configurables default to the ALSA and PulseAudio modules":
    check Mpg123WithAlsaConfigKey in registeredConfigKeys()
    check Mpg123WithPulseConfigKey in registeredConfigKeys()
    check mpg123WithAlsaRequested()
    check mpg123WithPulseRequested()
    check "--with-audio=pulse,alsa,dummy" in mpg123ConfigureOptions()

  test "turning a module off drops it, and dummy always stays":
    check mpg123AudioModules(withAlsa = false) == "pulse,dummy"
    check mpg123AudioModules(withPulse = false) == "alsa,dummy"
    check mpg123AudioModules(false, false) == "dummy"

  test "builds shared libraries only, for the generic x86-64 CPU set":
    let opts = mpg123ConfigureOptions()
    check "--disable-static" in opts
    check not opts.anyIt(it.startsWith("--with-cpu"))
