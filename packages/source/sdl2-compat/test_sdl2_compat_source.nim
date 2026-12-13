## Interface and graph-shape tests for the sdl2-compat source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sdl2-compat/repro" as sdl2CompatInterface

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

suite "sdl2CompatSource source recipe":
  test "pins the signed upstream release archive":
    let spec = registeredFetchSpec("sdl2CompatSource")
    check spec.url == Sdl2CompatSourceUrl
    check spec.url ==
      "https://www.libsdl.org/release/sdl2-compat-2.32.74.tar.gz"
    check spec.hashHex == Sdl2CompatSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2CompatSource")
    check versions.len == 1
    check versions[0].version == Sdl2CompatVersion
    check versions[0].sourceRevision == "release-" & Sdl2CompatVersion
    check versions[0].sourceRepository == Sdl2CompatSourceRepository

  test "builds against SDL3 3.4 headers and loads SDL3 at run time":
    check registeredAuthoredNativeBuildDeps("sdl2CompatSource") ==
      @Sdl2CompatNativeBuildDeps
    check registeredBuildDeps("sdl2CompatSource") == @Sdl2CompatBuildDeps
    check registeredRuntimeDeps("sdl2CompatSource") == @["sdl3 >=3.2.12"]

  test "mirrors Nixpkgs' X11 support with its default":
    check readConfigurable[bool]("package.sdl2CompatSource.x11") == true
    check sdl2CompatFeatureOptions(true) == @["SDL2COMPAT_X11=ON"]
    check sdl2CompatFeatureOptions(false) == @["SDL2COMPAT_X11=OFF"]

  test "fails configure without SDL3 and never searches the host":
    resetBuildActionRegistry()
    buildSdl2CompatSourcePackage()
    let configures = cmakeActions("configure")
    check configures.len == 1
    let cacheVars = configures[0].argByName("cacheVars").encodedValues()
    for option in Sdl2CompatCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL3=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("SDL2COMPAT_X11=ON"))
    check cacheVars.anyIt(it.endsWith("SDL2COMPAT_TESTS=OFF"))
    check configures[0].argByName("generator").encodedValue == "Ninja"

  test "installs sdl2.pc for pkg-config's `sdl2` module":
    check Sdl2CompatSrcPatches.len == 1
    check Sdl2CompatSrcPatches[0].contains("RENAME sdl2.pc")
    check Sdl2CompatSrcPatches[0].contains("sdl2-compat.pc")
    check Sdl2CompatSrcPatches[0].startsWith("grep -q ")
    check Sdl2CompatSrcPatches[0].endsWith(">> src/CMakeLists.txt")
    # The build applies it (the unit-mode graph emits no patch action).
    check "srcPatches = @Sdl2CompatSrcPatches" in RecipeSource

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2CompatSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2"]
