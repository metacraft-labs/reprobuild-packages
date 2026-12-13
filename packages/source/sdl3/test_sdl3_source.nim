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
  configures[0].argByName("cacheVars").encodedValues()

suite "sdl3Source source recipe":
  test "pins the signed upstream release archive":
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
    check versions[0].sourceRevision == "release-" & Sdl3Version
    check versions[0].sourceRepository == Sdl3SourceRepository

  test "declares the catalog libraries every enabled backend links":
    check registeredAuthoredNativeBuildDeps("sdl3Source") ==
      @Sdl3NativeBuildDeps
    check registeredBuildDeps("sdl3Source") == @Sdl3BuildDeps
    check registeredRuntimeDeps("sdl3Source") == @Sdl3RuntimeDeps

  test "mirrors Nixpkgs' options with its defaults":
    for option in ["x11", "alsa", "libudev", "libusb", "opengl", "vulkan",
        "tray"]:
      check readConfigurable[bool]("package.sdl3Source." & option) == true

  test "names every backend instead of leaving it to auto-detection":
    let cacheVars = defaultCacheVars()
    for option in Sdl3CmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    for enabled in ["SDL_X11=ON", "SDL_X11_XRANDR=ON", "SDL_X11_XDBE=ON",
        "SDL_X11_XSHAPE=ON", "SDL_X11_XSYNC=ON", "SDL_ALSA=ON",
        "SDL_LIBUDEV=ON", "SDL_HIDAPI_LIBUSB=ON", "SDL_OPENGL=ON",
        "SDL_OPENGLES=ON", "SDL_VULKAN=ON", "SDL_TRAY=ON"]:
      check cacheVars.anyIt(it.endsWith(enabled))
    for disabled in ["SDL_PULSEAUDIO=OFF", "SDL_PIPEWIRE=OFF",
        "SDL_WAYLAND=OFF", "SDL_KMSDRM=OFF", "SDL_DBUS=OFF", "SDL_JACK=OFF",
        "SDL_IBUS=OFF", "SDL_WAYLAND_LIBDECOR=OFF", "SDL_X11_XINPUT=OFF"]:
      check cacheVars.anyIt(it.endsWith(disabled))
    # Linked, not dlopen()ed by soname, so every dependency is a DT_NEEDED
    # entry that resolves to the catalog's build.
    check cacheVars.anyIt(it.endsWith("SDL_DEPS_SHARED=OFF"))
    check cacheVars.anyIt(it.endsWith(
      "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"))
    check cacheVars.anyIt(it.endsWith("SDL_TESTS=OFF"))
    check cacheVars.anyIt(it.endsWith("SDL_STATIC=OFF"))

  test "requires every enabled backend to configure":
    let cacheVars = defaultCacheVars()
    let required = cacheVars.filterIt(
      it.contains("REPRO_REQUIRED_FEATURES="))
    check required.len == 1
    for feature in ["X11", "X11_XRANDR", "ALSA", "LIBUDEV", "HIDAPI_LIBUSB",
        "OPENGL", "OPENGL_GLX", "VULKAN", "SDL_TRAY"]:
      check feature in required[0].split('=', 1)[1].split(';')
    check Sdl3SrcPatches.len == 2
    check Sdl3SrcPatches[0].contains("FATAL_ERROR")
    check Sdl3SrcPatches[0].contains("HAVE_${feature}")
    check Sdl3SrcPatches[0].endsWith("> src/" & Sdl3RequiredFeaturesFile)
    check Sdl3SrcPatches[1].contains("include(" & Sdl3RequiredFeaturesFile)
    check Sdl3SrcPatches[1].endsWith(">> src/CMakeLists.txt")

  test "an option turned off drops its backend and its requirement":
    let options = sdl3FeatureOptions(x11 = false, alsa = true,
      libudev = true, libusb = false, opengl = true, vulkan = true,
      tray = true)
    check "SDL_X11=OFF" in options
    check "SDL_X11_XRANDR=OFF" in options
    check "SDL_HIDAPI_LIBUSB=OFF" in options
    let required = options.filterIt(it.startsWith("REPRO_REQUIRED_FEATURES="))
    check required.len == 1
    let features = required[0].split('=', 1)[1].split(';')
    check "X11" notin features
    check "OPENGL_GLX" notin features
    check "HIDAPI_LIBUSB" notin features
    check "ALSA" in features
    check "OPENGL" in features

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl3Source")
    check artifacts.mapIt(it.artifactName) == @["sdl3"]
