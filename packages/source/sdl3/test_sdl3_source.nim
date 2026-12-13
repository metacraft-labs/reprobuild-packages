## Interface and graph-shape tests for the SDL3 source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/sdl3/repro" as sdl3Interface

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
  buildSdl3SourcePackage()
  let configures = cmakeActions("configure")
  check configures.len == 1
  check configures[0].argByName("generator").encodedValue == "Ninja"
  configures[0].argByName("cacheVars").encodedValues()

proc hasEntry(cacheVars: seq[string]; entry: string): bool =
  cacheVars.anyIt(it.endsWith(entry))

suite "sdl3Source source recipe":
  test "pins upstream's signed release archive":
    let spec = registeredFetchSpec("sdl3Source")
    check spec.url == Sdl3SourceUrl
    check spec.url == "https://www.libsdl.org/release/SDL3-3.4.22.tar.gz"
    check spec.hashHex == Sdl3SourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("sdl3Source")
    check versions.len == 1
    check versions[0].version == Sdl3Version
    check versions[0].sourceRevision == "release-3.4.22"
    check versions[0].sourceRepository == Sdl3SourceRepository

  test "the canonical interface names the same release and library":
    discard sdl3Interface.sdl3
    var found = false
    for pkg in registeredPackages():
      if pkg.packageName == "sdl3":
        found = true
        check pkg.executables.len == 0
        check pkg.libraries.mapIt(it.name) == @["libSDL3"]
        check pkg.libraries[0].kind == lkShared
        let versions = registeredVersions("sdl3")
        check versions.len == 1
        check versions[0].version == Sdl3Version
        check versions[0].sourceRepository == Sdl3SourceRepository
    check found

  test "builds against the catalog's backends":
    check registeredAuthoredNativeBuildDeps("sdl3Source") ==
      @Sdl3NativeBuildDeps
    check registeredBuildDeps("sdl3Source") == @Sdl3BuildDeps
    check registeredRuntimeDeps("sdl3Source") == @Sdl3RuntimeDeps
    # Everything SDL links or loads at run time ships with it.
    for dep in Sdl3BuildDeps:
      if dep != "xorgproto":
        check dep in Sdl3RuntimeDeps

  test "mirrors Nixpkgs' options with its Linux defaults":
    for option in ["x11", "alsa", "libudev", "libusb", "opengl", "vulkan",
        "tray"]:
      check readConfigurable[bool]("package.sdl3Source." & option) == true

  test "every requested backend is required":
    let all = sdl3FeatureOptions(true, true, true, true, true, true, true)
    check all[^1] == "REPRO_REQUIRED_FEATURES=" &
      "OPENGLES;X11;X11_XDBE;X11_XSHAPE;X11_XSYNC;X11_XRANDR;ALSA;LIBUDEV;" &
      "HIDAPI_LIBUSB;OPENGL;OPENGL_GLX;VULKAN;RENDER_VULKAN;SDL_TRAY"
    check "SDL_UNIX_CONSOLE_BUILD=OFF" in all
    for entry in ["SDL_X11=ON", "SDL_X11_XDBE=ON", "SDL_X11_XSHAPE=ON",
        "SDL_X11_XSYNC=ON", "SDL_X11_XRANDR=ON", "SDL_ALSA=ON",
        "SDL_LIBUDEV=ON", "SDL_HIDAPI_LIBUSB=ON", "SDL_OPENGL=ON",
        "SDL_VULKAN=ON", "SDL_RENDER_VULKAN=ON", "SDL_TRAY=ON"]:
      check entry in all

    # Off is off, and nothing is required of it. Without X11 (and with
    # Wayland off) upstream configures only a declared console build.
    let none = sdl3FeatureOptions(false, false, false, false, false, false,
      false)
    check none[^1] == "REPRO_REQUIRED_FEATURES=OPENGLES"
    check "SDL_UNIX_CONSOLE_BUILD=ON" in none
    for entry in none[0 ..< ^1]:
      if not entry.startsWith("SDL_UNIX_CONSOLE_BUILD="):
        check entry.endsWith("=OFF")

    # GLX is required only with both X11 and OpenGL.
    check sdl3FeatureOptions(false, true, true, true, true, true, true)[^1] ==
      "REPRO_REQUIRED_FEATURES=OPENGLES;ALSA;LIBUDEV;HIDAPI_LIBUSB;OPENGL;" &
      "VULKAN;RENDER_VULKAN;SDL_TRAY"

  test "configure fails when a requested backend did not configure":
    check Sdl3SrcPatches.len == 2
    check Sdl3SrcPatches[0].contains("foreach(feature IN LISTS " &
      "REPRO_REQUIRED_FEATURES)")
    check Sdl3SrcPatches[0].contains("if(NOT HAVE_${feature})")
    check Sdl3SrcPatches[0].contains("message(FATAL_ERROR")
    check Sdl3SrcPatches[0].endsWith("> src/" & Sdl3RequiredFeaturesFile)
    # Appended once, at the end of the top-level CMakeLists.txt, after
    # every backend check has run.
    check Sdl3SrcPatches[1].startsWith(
      "grep -q repro_required_features src/CMakeLists.txt || ")
    check Sdl3SrcPatches[1].contains("include(\"${CMAKE_CURRENT_SOURCE_DIR}/" &
      Sdl3RequiredFeaturesFile & "\")")
    check Sdl3SrcPatches[1].endsWith(">> src/CMakeLists.txt")

  test "names every backend and never falls back to the host":
    let cacheVars = defaultCacheVars()
    for option in Sdl3CmakeOptions:
      check cacheVars.hasEntry(option)
    for option in sdl3FeatureOptions(true, true, true, true, true, true,
        true):
      check cacheVars.hasEntry(option)
    check cacheVars.hasEntry("CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt")
    # Linked rather than loaded by soname, as Nixpkgs.
    check cacheVars.hasEntry("SDL_DEPS_SHARED=OFF")
    check cacheVars.hasEntry("SDL_SHARED=ON")
    check cacheVars.hasEntry("SDL_STATIC=OFF")
    check cacheVars.hasEntry("SDL_TEST_LIBRARY=ON")
    for backend in ["PULSEAUDIO", "PIPEWIRE", "JACK", "SNDIO", "OSS",
        "WAYLAND", "WAYLAND_LIBDECOR", "KMSDRM", "DBUS", "IBUS", "LIBURING",
        "FRIBIDI", "LIBTHAI", "OPENVR", "RPI", "ROCKCHIP", "VIVANTE",
        "X11_XCURSOR", "X11_XINPUT", "X11_XFIXES", "X11_XSCRNSAVER",
        "X11_XTEST", "TESTS", "INSTALL_TESTS", "EXAMPLES"]:
      check cacheVars.hasEntry("SDL_" & backend & "=OFF")
    for probe in ["LIBC_HAS_WORKING_LIBUNWIND",
        "LIBUNWIND_HAS_WORKINGLIBUNWIND",
        "PC_LIBUNWIND_HAS_WORKING_LIBUNWIND"]:
      check cacheVars.hasEntry(probe & "=OFF")

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl3Source")
    check artifacts.mapIt(it.artifactName) == @["libSDL3"]
