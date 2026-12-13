## Interface and graph-shape tests for the SDL2_ttf source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sdl2-ttf/repro" as sdl2TtfInterface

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

proc cmakeActions(subcommand: string): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.subcommand == subcommand:
      result.add(action)

proc defaultCacheVars(): seq[string] =
  resetBuildActionRegistry()
  buildSdl2TtfSourcePackage()
  let configures = cmakeActions("configure")
  check configures.len == 1
  check configures[0].argByName("generator").encodedValue == "Ninja"
  configures[0].argByName("cacheVars").encodedValues()

suite "sdl2TtfSource source recipe":
  test "pins upstream's signed release archive":
    let spec = registeredFetchSpec("sdl2TtfSource")
    check spec.url == Sdl2TtfSourceUrl
    check spec.url == "https://www.libsdl.org/projects/SDL_ttf/release/" &
      "SDL2_ttf-2.24.0.tar.gz"
    check spec.hashHex == Sdl2TtfSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2TtfSource")
    check versions.len == 1
    check versions[0].version == Sdl2TtfVersion
    check versions[0].sourceRevision == "release-2.24.0"
    check versions[0].sourceRepository == Sdl2TtfSourceRepository

  test "the canonical interface names the same release and library":
    discard sdl2TtfInterface.sdl2_ttf
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "sdl2-ttf":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["libSDL2_ttf"]
        check pkg.libraries[0].kind == lkShared
        let versions = registeredVersions("sdl2-ttf")
        check versions.len == 1
        check versions[0].version == Sdl2TtfVersion
        check versions[0].sourceRepository == Sdl2TtfSourceRepository
    check found

  test "links the catalog's SDL2 API and FreeType":
    check registeredAuthoredNativeBuildDeps("sdl2TtfSource") ==
      @Sdl2TtfNativeBuildDeps
    check registeredBuildDeps("sdl2TtfSource") == @Sdl2TtfBuildDeps
    check registeredRuntimeDeps("sdl2TtfSource") == @Sdl2TtfRuntimeDeps

  test "declares no options, as neither Nixpkgs nor Spack has one":
    expect CatchableError:
      discard readConfigurable[bool]("package.sdl2TtfSource.harfbuzz")

  test "uses the catalog's libraries, never vendored or host copies":
    let cacheVars = defaultCacheVars()
    for option in Sdl2TtfCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("SDL2TTF_VENDORED=OFF"))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("SDL2TTF_HARFBUZZ=OFF"))
    check cacheVars.anyIt(it.endsWith("BUILD_SHARED_LIBS=ON"))
    check cacheVars.anyIt(it.endsWith("SDL2TTF_SAMPLES=OFF"))

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2TtfSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2_ttf"]
