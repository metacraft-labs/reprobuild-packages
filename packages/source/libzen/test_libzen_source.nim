## Contract tests for the libzen source recipe and its interface.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/libzen/repro" as libzenInterface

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

suite "libzenSource source recipe":
  test "pins MediaArea's source release":
    let spec = registeredFetchSpec("libzenSource")
    check spec.kind == dfkTarball
    check spec.url == LibzenSourceUrl
    check spec.url.startsWith("https://mediaarea.net/download/source/libzen/")
    check spec.hashAlg == dshaSha256
    check spec.hashHex == LibzenSourceHash
    check spec.extractStrip == 1

    let versions = registeredVersions("libzenSource")
    check versions.len == 1
    check versions[0].version == LibzenVersion
    check versions[0].sourceRevision == "v" & LibzenVersion
    check versions[0].sourceUrl == LibzenSourceUrl
    check versions[0].sourceRepository == LibzenSourceRepository

  test "declares the autotools regeneration toolchain and no library":
    check registeredAuthoredNativeBuildDeps("libzenSource") ==
      @LibzenNativeBuildDeps
    check registeredBuildDeps("libzenSource").len == 0
    check registeredRuntimeDeps("libzenSource").len == 0

  test "regenerates configure and builds in upstream's project directory":
    resetBuildActionRegistry()
    buildLibzenSourcePackage()
    let script = configureScript()
    check "autoreconf -fi" in script
    check ("cd " & LibzenProjectDir & " &&") in script
    for option in LibzenConfigureOptions:
      check option in script
    check "--prefix=/usr" in script

  test "publishes the shared library":
    let artifacts = registeredArtifacts("libzenSource")
    check artifacts.mapIt(it.artifactName) == @["libZen"]
    check artifacts[0].packageName == "libzenSource"
    check artifacts[0].kind == dakLibrary

suite "libzen interface":
  test "names the library the recipe publishes":
    discard libzenInterface.libzen
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "libzen":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["libZen"]
    check found
