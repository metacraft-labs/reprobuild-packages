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

suite "sdl2TtfSource source recipe":
  test "pins the signed upstream release archive":
    let spec = registeredFetchSpec("sdl2TtfSource")
    check spec.url == Sdl2TtfSourceUrl
    check spec.url ==
      "https://www.libsdl.org/projects/SDL_ttf/release/SDL2_ttf-2.24.0.tar.gz"
    check spec.hashHex == Sdl2TtfSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2TtfSource")
    check versions.len == 1
    check versions[0].version == Sdl2TtfVersion
    check versions[0].sourceRevision == "release-" & Sdl2TtfVersion
    check versions[0].sourceRepository == Sdl2TtfSourceRepository

  test "builds against sdl2-compat and the catalog's libraries":
    check registeredAuthoredNativeBuildDeps("sdl2TtfSource") ==
      @Sdl2TtfNativeBuildDeps
    check registeredBuildDeps("sdl2TtfSource") == @Sdl2TtfBuildDeps
    check registeredRuntimeDeps("sdl2TtfSource") == @Sdl2TtfBuildDeps

  test "fails configure without SDL2 and never searches the host":
    resetBuildActionRegistry()
    buildSdl2TtfSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in Sdl2TtfCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("BUILD_SHARED_LIBS=ON"))
    check configures[0].argByName("generator").encodedValue == "Ninja"

  test "uses the catalog's FreeType, not the bundled copy":
    check "SDL2TTF_VENDORED=OFF" in Sdl2TtfCmakeOptions
    check "freetype >=2.10" in registeredBuildDeps("sdl2TtfSource")
    # HarfBuzz shaping stays off, as upstream's default and Spack have it.
    check "SDL2TTF_HARFBUZZ=OFF" in Sdl2TtfCmakeOptions
    check registeredBuildDeps("sdl2TtfSource").allIt(
      not it.startsWith("harfbuzz"))

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2TtfSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2_ttf"]
