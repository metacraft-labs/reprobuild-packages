## Interface and graph-shape tests for the SDL2_net source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sdl2-net/repro" as sdl2NetInterface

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

suite "sdl2NetSource source recipe":
  test "pins the signed upstream release archive":
    let spec = registeredFetchSpec("sdl2NetSource")
    check spec.url == Sdl2NetSourceUrl
    check spec.url ==
      "https://www.libsdl.org/projects/SDL_net/release/SDL2_net-2.4.0.tar.gz"
    check spec.hashHex == Sdl2NetSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2NetSource")
    check versions.len == 1
    check versions[0].version == Sdl2NetVersion
    check versions[0].sourceRevision == "release-" & Sdl2NetVersion
    check versions[0].sourceRepository == Sdl2NetSourceRepository

  test "builds against sdl2-compat and the catalog's libraries":
    check registeredAuthoredNativeBuildDeps("sdl2NetSource") ==
      @Sdl2NetNativeBuildDeps
    check registeredBuildDeps("sdl2NetSource") == @["sdl2-compat >=2.30"]
    check registeredRuntimeDeps("sdl2NetSource") == @["sdl2-compat >=2.30"]

  test "fails configure without SDL2 and never searches the host":
    resetBuildActionRegistry()
    buildSdl2NetSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in Sdl2NetCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("BUILD_SHARED_LIBS=ON"))
    check configures[0].argByName("generator").encodedValue == "Ninja"

  test "builds no sample programs":
    check "SDL2NET_SAMPLES=OFF" in Sdl2NetCmakeOptions

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2NetSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2_net"]
