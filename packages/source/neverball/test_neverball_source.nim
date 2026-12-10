## Interface and graph-shape tests for the Neverball source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/neverball/repro" as neverballInterface

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc hasArg(action: BuildActionDef; name: string): bool =
  action.call.arguments.anyIt(it.name == name)

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "neverballSource source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("neverballSource")
    check spec.url == NeverballSourceUrl
    check spec.url == "https://neverball.org/neverball-1.6.0.tar.gz"
    check spec.hashHex == NeverballSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("neverballSource")
    check versions.len == 1
    check versions[0].version == NeverballVersion
    check versions[0].sourceRevision == NeverballVersion
    check versions[0].sourceUrl == NeverballSourceUrl
    check versions[0].sourceRepository == NeverballSourceRepository

  test "declares the toolchain and the libraries the Makefile links":
    check registeredAuthoredNativeBuildDeps("neverballSource") ==
      @NeverballNativeBuildDeps
    check registeredBuildDeps("neverballSource") == @NeverballBuildDeps
    check registeredRuntimeDeps("neverballSource").len == 0
    for name in ["sdl2-compat", "sdl2-ttf", "libglvnd", "libpng", "libjpeg",
                 "libvorbis", "physfs"]:
      check NeverballBuildDeps.anyIt(it.split(' ')[0] == name)

  test "applies upstream's -fno-common fix and pkg-config flags":
    check NeverballSrcPatches.len == 3
    check NeverballSrcPatches[0].contains(
      "extern char text_input[MAXSTR];")
    check NeverballSrcPatches[0].endsWith("src/share/text.h")
    for probe in ["pkg-config --cflags sdl2 SDL2_ttf",
                  "pkg-config --libs sdl2",
                  "pkg-config --cflags libpng",
                  "pkg-config --libs libpng"]:
      check NeverballSrcPatches[1].contains(probe)
    check NeverballSrcPatches[1].endsWith(" src/Makefile")

  test "appends an install rule, quoted for sh":
    check NeverballInstallRules.contains("repro_install:")
    check NeverballInstallRules.contains(
      "\tcp neverball neverputt mapc $(DESTDIR)/usr/bin/")
    check NeverballInstallRules.contains(
      "\tcp -R data locale $(DESTDIR)/usr/share/neverball/")
    check NeverballSrcPatches[2] ==
      appendMakefileCommand(NeverballInstallRules, "src/Makefile")
    check NeverballSrcPatches[2].endsWith(" >> src/Makefile")
    check appendMakefileCommand(["it's"], "f") ==
      "printf '%s\\n' 'it'\\''s' >> f"
    resetBuildActionRegistry()
    buildNeverballSourcePackage()
    var patchers = 0
    for action in registeredBuildActions():
      if action.hasArg("argv") and action.argByName("argv").encodedValues().anyIt(
          it.contains(NeverballSrcPatches[2])):
        inc patchers
    check patchers == 1

  test "builds and installs with the data paths compiled in":
    check NeverballMakeVars == [
      "DATADIR=/usr/share/neverball/data",
      "LOCALEDIR=/usr/share/neverball/locale",
    ]
    resetBuildActionRegistry()
    buildNeverballSourcePackage()
    var builds, installs = 0
    for action in makeActions():
      let targets = action.argByName("targets").encodedValues()
      let vars = action.argByName("vars").encodedValues()
      for makeVar in NeverballMakeVars:
        check makeVar in vars
      if targets.len == 0:
        inc builds
      elif targets == @[NeverballInstallTarget]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]

  test "publishes both games and the map compiler":
    let artifacts = registeredArtifacts("neverballSource")
    check artifacts.mapIt(it.artifactName) ==
      @["neverball", "neverputt", "mapc"]
    for artifact in artifacts:
      check artifact.kind == dakExecutable
      check artifact.packageName == "neverballSource"

  test "the canonical interface names the same programs":
    discard neverballInterface.neverball
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "neverball":
        found = true
        var names: seq[string]
        for exe in pkg.executables:
          names.add(exe.exportName)
        check names == @["neverball", "neverputt", "mapc"]
        check pkg.libraries.len == 0
        let versions = registeredVersions("neverball")
        check versions.len == 1
        check versions[0].version == NeverballVersion
        check versions[0].sourceRepository == NeverballSourceRepository
    check found
