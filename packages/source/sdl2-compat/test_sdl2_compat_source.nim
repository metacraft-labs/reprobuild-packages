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

proc defaultCacheVars(): seq[string] =
  resetBuildActionRegistry()
  buildSdl2CompatSourcePackage()
  let configures = cmakeActions("configure")
  check configures.len == 1
  check configures[0].argByName("generator").encodedValue == "Ninja"
  configures[0].argByName("cacheVars").encodedValues()

suite "sdl2CompatSource source recipe":
  test "pins upstream's signed release archive":
    let spec = registeredFetchSpec("sdl2CompatSource")
    check spec.url == Sdl2CompatSourceUrl
    check spec.url ==
      "https://www.libsdl.org/release/sdl2-compat-2.32.76.tar.gz"
    check spec.hashHex == Sdl2CompatSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl2CompatSource")
    check versions.len == 1
    check versions[0].version == Sdl2CompatVersion
    check versions[0].sourceRevision == "release-2.32.76"
    check versions[0].sourceRepository == Sdl2CompatSourceRepository

  test "the canonical interface names the same release and library":
    discard sdl2CompatInterface.sdl2_compat
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "sdl2-compat":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["libSDL2"]
        check pkg.libraries[0].kind == lkShared
        let versions = registeredVersions("sdl2-compat")
        check versions.len == 1
        check versions[0].version == Sdl2CompatVersion
        check versions[0].sourceRepository == Sdl2CompatSourceRepository
    check found

  test "builds on the catalog's SDL3 and loads it at run time":
    check registeredAuthoredNativeBuildDeps("sdl2CompatSource") ==
      @Sdl2CompatNativeBuildDeps
    check registeredBuildDeps("sdl2CompatSource") == @Sdl2CompatBuildDeps
    check registeredRuntimeDeps("sdl2CompatSource") ==
      @Sdl2CompatRuntimeDeps
    # Headers from SDL 3.4 at build time; at run time the library refuses
    # an SDL3 older than 3.2.12 (`SDL3_REQUIRED_VER`).
    check "sdl3 >=3.4.0" in Sdl2CompatBuildDeps
    check Sdl2CompatRuntimeDeps == ["sdl3 >=3.2.12"]

  test "mirrors Nixpkgs' X11 support with its default":
    check readConfigurable[bool]("package.sdl2CompatSource.x11") == true
    check sdl2CompatFeatureOptions(true) == @["SDL2COMPAT_X11=ON"]
    check sdl2CompatFeatureOptions(false) == @["SDL2COMPAT_X11=OFF"]

  test "requires SDL3's package and never falls back to the host":
    let cacheVars = defaultCacheVars()
    for option in Sdl2CompatCmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    check cacheVars.anyIt(it.endsWith("SDL2COMPAT_X11=ON"))
    check cacheVars.anyIt(it.endsWith("CMAKE_REQUIRE_FIND_PACKAGE_SDL3=ON"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("SDL2COMPAT_TESTS=OFF"))
    check cacheVars.anyIt(it.endsWith("SDL2COMPAT_STATIC=OFF"))

  test "installs sdl2.pc beside sdl2-compat.pc":
    check Sdl2CompatSrcPatches.len == 1
    check Sdl2CompatSrcPatches[0].startsWith(
      "grep -q 'RENAME sdl2.pc' src/CMakeLists.txt || ")
    check Sdl2CompatSrcPatches[0].contains(
      "install(FILES \"${CMAKE_CURRENT_BINARY_DIR}/sdl2-compat.pc\" " &
      "DESTINATION \"${CMAKE_INSTALL_LIBDIR}/pkgconfig\" RENAME sdl2.pc)")
    check Sdl2CompatSrcPatches[0].endsWith(">> src/CMakeLists.txt")

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl2CompatSource")
    check artifacts.mapIt(it.artifactName) == @["libSDL2"]
