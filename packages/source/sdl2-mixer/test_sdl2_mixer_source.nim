## Interface and graph-shape tests for the SDL2_mixer source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sdl2-mixer/repro" as sdl2MixerInterface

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

suite "sdl2MixerSource source recipe":
  test "pins the signed upstream release archive":
    let spec = registeredFetchSpec("sdl2MixerSource")
    check spec.url == Sdl2MixerSourceUrl
    check spec.url ==
      "https://www.libsdl.org/projects/SDL_mixer/release/SDL2_mixer-2.8.2.tar.gz"
    check spec.hashHex == Sdl2MixerSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2MixerSource")
    check versions.len == 1
    check versions[0].version == Sdl2MixerVersion
    check versions[0].sourceRevision == "release-" & Sdl2MixerVersion
    check versions[0].sourceRepository == Sdl2MixerSourceRepository

  test "builds against sdl2-compat and the catalog's libraries":
    check registeredAuthoredNativeBuildDeps("sdl2MixerSource") ==
      @Sdl2MixerNativeBuildDeps
    check registeredBuildDeps("sdl2MixerSource") == @Sdl2MixerBuildDeps
    check registeredRuntimeDeps("sdl2MixerSource") == @Sdl2MixerBuildDeps

  test "fails configure without SDL2 and never searches the host":
    resetBuildActionRegistry()
    buildSdl2MixerSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in Sdl2MixerCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("BUILD_SHARED_LIBS=ON"))
    check configures[0].argByName("generator").encodedValue == "Ninja"

  test "links the catalog's libvorbis and uses only bundled decoders":
    check "SDL2MIXER_VORBIS=VORBISFILE" in Sdl2MixerCmakeOptions
    check "SDL2MIXER_DEPS_SHARED=OFF" in Sdl2MixerCmakeOptions
    check "SDL2MIXER_VENDORED=OFF" in Sdl2MixerCmakeOptions
    for bundled in ["SDL2MIXER_MIDI_TIMIDITY=ON"]:
      check bundled in Sdl2MixerCmakeOptions
    for unavailable in ["SDL2MIXER_OPUS=OFF", "SDL2MIXER_MOD=OFF",
        "SDL2MIXER_WAVPACK=OFF", "SDL2MIXER_GME=OFF",
        "SDL2MIXER_MIDI_FLUIDSYNTH=OFF"]:
      check unavailable in Sdl2MixerCmakeOptions
    # MP3 is off: no bundled minimp3, no mpg123.
    check "SDL2MIXER_MP3=OFF" in Sdl2MixerCmakeOptions
    check "SDL2MIXER_MP3=ON" notin Sdl2MixerCmakeOptions
    check "SDL2MIXER_MP3_MINIMP3=ON" notin Sdl2MixerCmakeOptions
    # FLAC is off: no bundled dr_flac, no libFLAC.
    check "SDL2MIXER_FLAC=OFF" in Sdl2MixerCmakeOptions
    check "SDL2MIXER_FLAC=ON" notin Sdl2MixerCmakeOptions
    check "SDL2MIXER_FLAC_DRFLAC=ON" notin Sdl2MixerCmakeOptions

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2MixerSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2_mixer"]
