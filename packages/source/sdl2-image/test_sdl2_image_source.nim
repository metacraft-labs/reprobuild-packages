## Interface and graph-shape tests for the SDL2_image source recipe.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sdl2-image/repro" as sdl2ImageInterface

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

suite "sdl2ImageSource source recipe":
  test "pins the signed upstream release archive":
    let spec = registeredFetchSpec("sdl2ImageSource")
    check spec.url == Sdl2ImageSourceUrl
    check spec.url ==
      "https://www.libsdl.org/projects/SDL_image/release/SDL2_image-2.8.12.tar.gz"
    check spec.hashHex == Sdl2ImageSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2ImageSource")
    check versions.len == 1
    check versions[0].version == Sdl2ImageVersion
    check versions[0].sourceRevision == "release-" & Sdl2ImageVersion
    check versions[0].sourceRepository == Sdl2ImageSourceRepository

  test "builds against sdl2-compat and the catalog's libraries":
    check registeredAuthoredNativeBuildDeps("sdl2ImageSource") ==
      @Sdl2ImageNativeBuildDeps
    check registeredBuildDeps("sdl2ImageSource") == @["sdl2-compat >=2.30"]
    check registeredRuntimeDeps("sdl2ImageSource") == @["sdl2-compat >=2.30"]

  test "fails configure without SDL2 and never searches the host":
    resetBuildActionRegistry()
    buildSdl2ImageSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in Sdl2ImageCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("BUILD_SHARED_LIBS=ON"))
    check configures[0].argByName("generator").encodedValue == "Ninja"

  test "fails configure for any enabled format whose library is missing":
    check "SDL2IMAGE_STRICT=ON" in Sdl2ImageCmakeOptions
    check "SDL2IMAGE_VENDORED=OFF" in Sdl2ImageCmakeOptions
    check "SDL2IMAGE_BACKEND_STB=ON" in Sdl2ImageCmakeOptions
    for unavailable in ["SDL2IMAGE_TIF=OFF", "SDL2IMAGE_WEBP=OFF",
        "SDL2IMAGE_AVIF=OFF", "SDL2IMAGE_JXL=OFF"]:
      check unavailable in Sdl2ImageCmakeOptions

  test "applies upstream's LBM loader fix once":
    let patches = sdl2ImageSrcPatches()
    check patches.len == Sdl2ImagePatches.len
    for i, patchFile in Sdl2ImagePatches:
      check fileExists(currentSourcePath().parentDir() / patchFile)
      check patches[i].contains("patch -d src -p1 -R -s -f --dry-run < ./" &
        patchFile)
      check patches[i].endsWith("patch -d src -p1 -s -f < ./" & patchFile &
        "; fi")
    check "patch" in registeredAuthoredNativeBuildDeps("sdl2ImageSource")

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2ImageSource")
    check artifacts.mapIt(it.artifactName) == @["sdl2Image"]
