## Contract tests for the mediainfo source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/mediainfo/repro" as mediainfoInterface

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

suite "mediainfoSource source recipe":
  test "pins MediaArea's source release":
    let spec = registeredFetchSpec("mediainfoSource")
    check spec.kind == dfkTarball
    check spec.url == MediainfoSourceUrl
    check spec.url.startsWith(
      "https://mediaarea.net/download/source/mediainfo/")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == MediainfoSourceHash
    check spec.extractStrip == 1

    let versions = registeredVersions("mediainfoSource")
    check versions.len == 1
    check versions[0].version == MediainfoVersion
    check versions[0].sourceRevision == "v" & MediainfoVersion
    check versions[0].sourceUrl == MediainfoSourceUrl
    check versions[0].sourceRepository == MediainfoSourceRepository

  test "links MediaInfoLib, ZenLib and zlib":
    check registeredAuthoredNativeBuildDeps("mediainfoSource") ==
      @MediainfoNativeBuildDeps
    check registeredBuildDeps("mediainfoSource") == @MediainfoBuildDeps
    check registeredRuntimeDeps("mediainfoSource") == @MediainfoBuildDeps

  test "builds the command-line project, not the GUI":
    resetBuildActionRegistry()
    buildMediainfoSourcePackage()
    let script = configureScript()
    check "autoreconf -fi" in script
    check ("cd " & MediainfoProjectDir & " &&") in script
    check "--prefix=/usr" in script
    check "Project/GNU/GUI" notin script

  test "finds MediaInfoLib and ZenLib through pkg-config only":
    resetBuildActionRegistry()
    buildMediainfoSourcePackage()
    let script = configureScript()
    for patch in MediainfoSourcePatches:
      check patch in script
    check script.find(MediainfoSourcePatches[0]) <
      script.find("autoreconf -fi")

  test "publishes the mediainfo executable":
    let artifacts = registeredArtifacts("mediainfoSource")
    check artifacts.mapIt(it.artifactName) == @["mediainfo"]
    check artifacts[0].packageName == "mediainfoSource"
    check artifacts[0].kind == dakExecutable

suite "mediainfo interface":
  test "names the executable the recipe publishes":
    discard mediainfoInterface.mediainfo
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "mediainfo":
        found = true
        check pkg.executables.mapIt(it.exportName) == @["mediainfo"]
        check pkg.libraries.len == 0
        check pkg.tarballProvisioning.len == 0
    check found
