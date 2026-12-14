## Interface and graph-shape tests for the SDL2_image source recipe.

import std/[os, osproc, sequtils, strutils, unittest]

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

const RecipeSource = staticRead("repro.nim")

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
    check registeredBuildDeps("sdl2ImageSource") == @Sdl2ImageBuildDeps
    check registeredRuntimeDeps("sdl2ImageSource") == @Sdl2ImageBuildDeps
    for dep in ["libpng >=1.6", "libjpeg", "zlib >=1.2.11"]:
      check dep in registeredBuildDeps("sdl2ImageSource")
    # Every tool the source edits run is declared; `patch` has no provider.
    check "patch" notin registeredAuthoredNativeBuildDeps("sdl2ImageSource")
    for tool in ["grep", "sed"]:
      check tool in registeredAuthoredNativeBuildDeps("sdl2ImageSource")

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
    # PNG and JPEG through the catalog's libpng and libjpeg, not stb_image.
    check "SDL2IMAGE_BACKEND_STB=OFF" in Sdl2ImageCmakeOptions
    check "SDL2IMAGE_BACKEND_STB=ON" notin Sdl2ImageCmakeOptions
    check "SDL2IMAGE_PNG=ON" in Sdl2ImageCmakeOptions
    check "SDL2IMAGE_JPG=ON" in Sdl2ImageCmakeOptions
    for unavailable in ["SDL2IMAGE_TIF=OFF", "SDL2IMAGE_WEBP=OFF",
        "SDL2IMAGE_AVIF=OFF", "SDL2IMAGE_JXL=OFF"]:
      check unavailable in Sdl2ImageCmakeOptions

  test "the build applies the source edits":
    check "srcPatches = sdl2ImageSrcPatches()" in RecipeSource
    check not dirExists(currentSourcePath().parentDir() / "patches")

  test "the LBM edit takes upstream 7c5ff89's bitplane condition":
    # HAM: 6 or 8 planes only. Otherwise at most 8, or exactly 24.
    check Sdl2ImageLbmNew ==
      "if ( !pbm && (flagHAM ? (nbplanes != 6 && nbplanes != 8) : " &
        "(nbplanes > 8 && nbplanes != 24)) ) {"

  test "XCF is off and the XPM edit adds upstream 0e13757's check":
    check "SDL2IMAGE_XCF=OFF" in Sdl2ImageCmakeOptions
    check "SDL2IMAGE_GIF=OFF" in Sdl2ImageCmakeOptions
    check Sdl2ImageXpmAnchor == "        p = line + cpp + 1;"
    check Sdl2ImageXpmCheck[0] ==
      "        if (p >= (line + SDL_strlen(line))) {"

  test "the source edits rewrite the 2.8.12 lines once and fail otherwise":
    # Run the emitted commands on copies of the 2.8.12 lines.
    let work = getTempDir() / "sdl2-image-srcpatches-" & $getCurrentProcessId()
    createDir(work / "src" / "src")
    defer: removeDir(work)
    let lbm = work / Sdl2ImageLbmFile
    let xpm = work / Sdl2ImageXpmFile
    writeFile(lbm, "    " & Sdl2ImageLbmOld & "\n" & Sdl2ImageLbmPaletteOld &
      "\n")
    writeFile(xpm, "a\n" & Sdl2ImageXpmAnchor & "\nb\n")
    let commands = sdl2ImageSrcPatches()
    check commands.len == 3
    for round in 1 .. 2:
      for command in commands:
        let (output, code) = execCmdEx(command, workingDir = work)
        check code == 0
        if code != 0: echo output
    check readFile(lbm) == "    " & Sdl2ImageLbmNew & "\n" &
      Sdl2ImageLbmPaletteNew & "\n"
    var guarded = "a\n" & Sdl2ImageXpmAnchor & "\n"
    for line in Sdl2ImageXpmCheck:
      guarded.add(line & "\n")
    check readFile(xpm) == guarded & "b\n"
    writeFile(lbm, "unrelated\n")
    check execCmdEx(commands[0], workingDir = work).exitCode != 0
    check execCmdEx(commands[1], workingDir = work).exitCode != 0
    writeFile(xpm, "unrelated\n")
    check execCmdEx(commands[2], workingDir = work).exitCode != 0

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2ImageSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2_image"]
