## Interface and graph-shape tests for the sdl-gamecontrollerdb source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc configureScript(): string =
  for action in registeredBuildActions():
    if action.commandStatsId == "autotools_package.configure":
      return action.argByName("argv").encodedValues().join(" ")
  raise newException(ValueError, "no configure action")

suite "sdlGamecontrollerdbSource source recipe":
  test "pins the database file at one upstream commit":
    let spec = registeredFetchSpec("sdlGamecontrollerdbSource")
    check spec.url == SdlGamecontrollerdbSourceUrl
    check spec.url ==
      "https://raw.githubusercontent.com/mdqinc/SDL_GameControllerDB/" &
        "7593c5fe37f730b9a0dba7f60e1cb2d22ee6e4de/gamecontrollerdb.txt"
    check spec.hashHex == SdlGamecontrollerdbSourceHash
    check spec.hashAlg == dshaSha256
    # The file is the source: it is fetched whole, not unpacked.
    check spec.kind == dfkDataFile

    let versions = registeredVersions("sdlGamecontrollerdbSource")
    check versions.len == 1
    check versions[0].version == SdlGamecontrollerdbVersion
    check versions[0].sourceRevision == SdlGamecontrollerdbCommit
    check SdlGamecontrollerdbCommit in versions[0].sourceUrl
    check versions[0].sourceRepository == SdlGamecontrollerdbSourceRepository

  test "is data: no compiler and no libraries":
    check registeredAuthoredNativeBuildDeps("sdlGamecontrollerdbSource") ==
      @["make"]
    check registeredBuildDeps("sdlGamecontrollerdbSource").len == 0
    check registeredRuntimeDeps("sdlGamecontrollerdbSource").len == 0

  test "installs the file where nixpkgs does":
    check SdlGamecontrollerdbInstallPath == "usr/share/gamecontrollerdb.txt"
    resetBuildActionRegistry()
    buildSdlGamecontrollerdbSourcePackage()
    check SdlGamecontrollerdbMakefile in configureScript()
    check ("cp source $(DESTDIR)/" & SdlGamecontrollerdbInstallPath) in
      SdlGamecontrollerdbMakefile
    var installs = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["meson", "cmake"]
      if action.call.packageName == "make" and
          action.argByName("targets").encodedValues() == @["install"]:
        inc installs
        check action.argByName("vars").encodedValues().anyIt(
          it.startsWith("DESTDIR="))
    check installs == 1

  test "publishes the database as files":
    let artifacts = registeredArtifacts("sdlGamecontrollerdbSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "sdlGamecontrollerdbSource"
    check artifacts[0].artifactName == "gamecontrollerdb"
    check artifacts[0].kind == dakFiles
