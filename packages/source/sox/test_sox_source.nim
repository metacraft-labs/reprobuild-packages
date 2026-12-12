## Contract tests for the sox (sox_ng) source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sox/repro" as soxInterface

proc configureScript(): string =
  ## The shell line of the recipe's configure action.
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      for arg in action.call.arguments:
        if arg.name == "argv":
          let argv = arg.encodedValue.split('\x1f')
          if argv.len == 3 and argv[0] == "sh" and argv[1] == "-c":
            return argv[2]
  raise newException(ValueError, "no configure action was registered")

proc configureScriptFor(alsa, oggVorbis, png: bool): string =
  ## The configure line the recipe registers for the given option values.
  setConfigurable[bool](SoxAlsaConfigKey, alsa)
  setConfigurable[bool](SoxOggVorbisConfigKey, oggVorbis)
  setConfigurable[bool](SoxPngConfigKey, png)
  try:
    resetBuildActionRegistry()
    buildSoxSourcePackage()
    result = configureScript()
  finally:
    resetConfigurable(SoxAlsaConfigKey)
    resetConfigurable(SoxOggVorbisConfigKey)
    resetConfigurable(SoxPngConfigKey)

suite "soxSource source recipe":
  test "pins the sox_ng release tarball":
    let spec = registeredFetchSpec("soxSource")
    check spec.kind == dfkTarball
    check spec.url == SoxSourceUrl
    check spec.url.startsWith(
      "https://codeberg.org/sox_ng/sox_ng/releases/download/")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == SoxSourceHash
    check spec.extractStrip == 1

    let versions = registeredVersions("soxSource")
    check versions.len == 1
    check versions[0].version == SoxVersion
    check versions[0].sourceRevision == "sox_ng-" & SoxVersion
    check versions[0].sourceUrl == SoxSourceUrl
    check versions[0].sourceRepository == SoxSourceRepository

  test "links alsa-lib, libogg, libvorbis, libpng and zlib":
    check registeredAuthoredNativeBuildDeps("soxSource") ==
      @SoxNativeBuildDeps
    check registeredBuildDeps("soxSource") == @SoxBuildDeps
    check registeredRuntimeDeps("soxSource") == @SoxBuildDeps
    for dep in registeredBuildDeps("soxSource"):
      for excluded in ["flac", "libmad", "lame", "twolame"]:
        check not dep.startsWith(excluded)

  test "the options are registered and default to on":
    for key in [SoxAlsaConfigKey, SoxOggVorbisConfigKey, SoxPngConfigKey]:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key)
    check soxRequestedConfigureOptions() == soxConfigureOptions()

  test "the default build installs the classic names and asks for each format":
    resetBuildActionRegistry()
    buildSoxSourcePackage()
    let script = configureScript()
    check "autoreconf" notin script
    for option in SoxFixedConfigureOptions:
      check option in script
    for option in ["--enable-replace", "--with-alsa", "--with-oggvorbis",
                   "--with-png", "--without-flac", "--without-mad",
                   "--without-lame", "--without-mp3"]:
      check option in script
    check "--prefix=/usr" in script

  test "each option turns its format off on its own":
    let noAlsa = configureScriptFor(false, true, true)
    check "--without-alsa" in noAlsa
    check "--with-alsa " notin noAlsa
    check "--with-oggvorbis" in noAlsa
    let noVorbis = configureScriptFor(true, false, true)
    check "--without-oggvorbis" in noVorbis
    check "--with-alsa" in noVorbis
    let noPng = configureScriptFor(true, true, false)
    check "--without-png" in noPng
    check "--with-png" notin noPng
    check soxConfigureOptions(png = false).count("--without-png") == 1

  test "publishes sox, soxi and the library":
    let artifacts = registeredArtifacts("soxSource")
    check artifacts.mapIt(it.artifactName) == @["sox", "soxi", "libSoxNg"]
    check artifacts.allIt(it.packageName == "soxSource")
    check artifacts[0].kind == dakExecutable
    check artifacts[1].kind == dakExecutable
    check artifacts[2].kind == dakLibrary

suite "sox interface":
  test "names the executables and the library the recipe publishes":
    discard soxInterface.sox
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "sox":
        found = true
        check pkg.executables.mapIt(it.exportName) == @["sox", "soxi"]
        check pkg.libraries.mapIt(it.name) == @["libSoxNg"]
    check found
