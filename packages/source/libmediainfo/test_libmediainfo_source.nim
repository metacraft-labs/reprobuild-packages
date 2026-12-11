## Contract tests for the libmediainfo source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/libmediainfo/repro" as libmediainfoInterface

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

suite "libmediainfoSource source recipe":
  test "pins MediaArea's source release":
    let spec = registeredFetchSpec("libmediainfoSource")
    check spec.kind == dfkTarball
    check spec.url == LibmediainfoSourceUrl
    check spec.url.startsWith(
      "https://mediaarea.net/download/source/libmediainfo/")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == LibmediainfoSourceHash
    check spec.extractStrip == 1

    let versions = registeredVersions("libmediainfoSource")
    check versions.len == 1
    check versions[0].version == LibmediainfoVersion
    check versions[0].sourceRevision == "v" & LibmediainfoVersion
    check versions[0].sourceUrl == LibmediainfoSourceUrl
    check versions[0].sourceRepository == LibmediainfoSourceRepository

  test "links ZenLib and zlib, and nothing else":
    check registeredAuthoredNativeBuildDeps("libmediainfoSource") ==
      @LibmediainfoNativeBuildDeps
    check registeredBuildDeps("libmediainfoSource") == @LibmediainfoBuildDeps
    check registeredRuntimeDeps("libmediainfoSource") ==
      @LibmediainfoBuildDeps
    for dep in registeredBuildDeps("libmediainfoSource"):
      check not dep.startsWith("curl")

  test "regenerates configure and turns the network readers off":
    resetBuildActionRegistry()
    buildLibmediainfoSourcePackage()
    let script = configureScript()
    check "autoreconf -fi" in script
    check ("cd " & LibmediainfoProjectDir & " &&") in script
    for option in LibmediainfoConfigureOptions:
      check option in script
    check "--without-libcurl" in script
    check "--with-libcurl " notin script

  test "finds ZenLib through pkg-config only":
    resetBuildActionRegistry()
    buildLibmediainfoSourcePackage()
    let script = configureScript()
    for patch in LibmediainfoSourcePatches:
      check patch in script
    check script.find(LibmediainfoSourcePatches[0]) <
      script.find("autoreconf -fi")

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libmediainfoSource")
    check artifacts.mapIt(it.artifactName) == @["libMediainfo"]
    check artifacts[0].packageName == "libmediainfoSource"
    check artifacts[0].kind == dakLibrary

suite "libmediainfo interface":
  test "names the library the recipe publishes":
    discard libmediainfoInterface.libmediainfo
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "libmediainfo":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["libMediainfo"]
    check found
