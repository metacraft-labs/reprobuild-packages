## Interface and graph-shape tests for the SDL3 source recipe.

import std/[os, osproc, sequtils, strutils, unittest]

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

const RecipeSource = staticRead("repro.nim")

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
    # Wayland: the client libraries, the keymap library, the scanner and
    # EGL/GLES from mesa. libglvnd has no vendor for that mesa.
    for dep in ["wayland >=1.18", "wayland-protocols", "libxkbcommon >=0.5",
        "mesa"]:
      check dep in registeredBuildDeps("sdl3Source")
    for dep in ["wayland >=1.18", "libxkbcommon >=0.5", "mesa"]:
      check dep in registeredRuntimeDeps("sdl3Source")
    check "wayland-scanner" in registeredAuthoredNativeBuildDeps("sdl3Source")
    check "libglvnd" notin registeredBuildDeps("sdl3Source")
    check "libglvnd" notin registeredRuntimeDeps("sdl3Source")

  test "mirrors Nixpkgs' options with its defaults":
    for option in ["wayland", "x11", "alsa", "libudev", "libusb", "opengl",
        "vulkan", "tray"]:
      check readConfigurable[bool]("package.sdl3Source." & option) == true

  test "names every backend instead of leaving it to auto-detection":
    let cacheVars = defaultCacheVars()
    for option in Sdl3CmakeOptions:
      check cacheVars.anyIt(it.endsWith(option))
    for enabled in ["SDL_WAYLAND=ON", "SDL_X11=ON", "SDL_X11_XRANDR=ON",
        "SDL_X11_XDBE=ON",
        "SDL_X11_XSHAPE=ON", "SDL_X11_XSYNC=ON", "SDL_ALSA=ON",
        "SDL_LIBUDEV=ON", "SDL_HIDAPI_LIBUSB=ON", "SDL_OPENGL=ON",
        "SDL_OPENGLES=ON", "SDL_VULKAN=ON", "SDL_TRAY=ON"]:
      check cacheVars.anyIt(it.endsWith(enabled))
    for disabled in ["SDL_PULSEAUDIO=OFF", "SDL_PIPEWIRE=OFF",
        "SDL_KMSDRM=OFF", "SDL_DBUS=OFF", "SDL_JACK=OFF",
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
    let features = required[0].split('=', 1)[1].split(';')
    for feature in ["WAYLAND", "X11", "X11_XRANDR", "ALSA", "LIBUDEV",
        "HIDAPI_LIBUSB", "OPENGL_EGL", "OPENGL", "OPENGLES", "VULKAN",
        "SDL_TRAY"]:
      check feature in features
    # The catalog's mesa has no GLX.
    check "OPENGL_GLX" notin features
    check Sdl3SrcPatches.len == 3
    check Sdl3SrcPatches[0].contains("FATAL_ERROR")
    check Sdl3SrcPatches[0].contains("HAVE_${feature}")
    check Sdl3SrcPatches[0].endsWith("> src/" & Sdl3RequiredFeaturesFile)
    check Sdl3SrcPatches[1].contains("include(" & Sdl3RequiredFeaturesFile)
    check Sdl3SrcPatches[1].endsWith(">> src/CMakeLists.txt")
    # The build applies them (the unit-mode graph emits no patch action).
    check "srcPatches = @Sdl3SrcPatches" in RecipeSource

  test "guards both wl_fixes call sites once, and fails otherwise":
    # The two SDL 3.4.22 call sites, run through the emitted command.
    const callSite =
      "    if (d->wl_fixes && wl_fixes_get_version(d->wl_fixes) >= " &
        "WL_FIXES_ACK_GLOBAL_REMOVE_SINCE_VERSION) {\n" &
      "        wl_fixes_ack_global_remove(d->wl_fixes, registry, id);\n" &
      "    }\n"
    let original = "static void a(void)\n{\n" & callSite & "}\n" &
      "static void b(void)\n{\nack_remove:\n" & callSite & "}\n"
    let guarded = "#ifdef WL_FIXES_ACK_GLOBAL_REMOVE_SINCE_VERSION\n" &
      callSite & "#else\n    (void)registry;\n    (void)id;\n#endif\n"
    let work = getTempDir() / "sdl3-srcpatches-" & $getCurrentProcessId()
    let file = work / Sdl3WaylandVideoFile
    createDir(file.parentDir)
    defer: removeDir(work)
    writeFile(file, original)
    for round in 1 .. 2:
      let (output, code) = execCmdEx(Sdl3SrcPatches[2], workingDir = work)
      check code == 0
      if code != 0: echo output
    check readFile(file) == "static void a(void)\n{\n" & guarded & "}\n" &
      "static void b(void)\n{\nack_remove:\n" & guarded & "}\n"
    # A source without the call sites fails the step.
    writeFile(file, "unrelated\n")
    check execCmdEx(Sdl3SrcPatches[2], workingDir = work).exitCode != 0
    check "sed" in registeredAuthoredNativeBuildDeps("sdl3Source")

  test "an option turned off drops its backend and its requirement":
    let options = sdl3FeatureOptions(wayland = false, x11 = false,
      alsa = true,
      libudev = true, libusb = false, opengl = true, vulkan = true,
      tray = true)
    check "SDL_WAYLAND=OFF" in options
    check "SDL_X11=OFF" in options
    check "SDL_X11_XRANDR=OFF" in options
    check "SDL_HIDAPI_LIBUSB=OFF" in options
    let required = options.filterIt(it.startsWith("REPRO_REQUIRED_FEATURES="))
    check required.len == 1
    let features = required[0].split('=', 1)[1].split(';')
    check "WAYLAND" notin features
    check "X11" notin features
    check "OPENGL_GLX" notin features
    check "HIDAPI_LIBUSB" notin features
    check "ALSA" in features
    check "OPENGL" in features
    check "OPENGL_EGL" in features

  test "publishes the library alone":
    let artifacts = registeredArtifacts("sdl3Source")
    check artifacts.mapIt(it.artifactName) == @["libSDL3"]
