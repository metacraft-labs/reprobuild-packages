## SDL3 built from its upstream release.
##
## SDL (Simple DirectMedia Layer) 3 gives games and multimedia programs one
## portable API for windows, rendering, audio, input, haptics, cameras and
## timers. Programs written for SDL 2 reach it through `sdl2-compat`.
##
## Source: the release archive `SDL3-3.4.22.tar.gz` from libsdl.org (the
## GitHub release asset is byte-identical). Upstream publishes no checksum
## file; the archive carries detached OpenPGP signatures (`.sig`) by Sam
## Lantinga, and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377
## A776 3BE6 and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B).
## The SHA-256 below is that of the verified archive.
##
## License: zlib.
## Verification: the contract tests check the fetch, the dependencies and the
## configure options.
## `packages/source/sdl2-compat/tests/verify_sdl2_family.py` checks a built
## family: a C program linked against SDL2 and each add-on opens a window on
## the dummy video driver, plays audio on the dummy audio driver and must load
## `libSDL3.so.0` from this recipe's install.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## libraries, the shared library plus the `SDL3_test` archive (as Nixpkgs).
## Dependencies are linked rather than loaded by soname at run time
## (`SDL_DEPS_SHARED=OFF`, as Nixpkgs), so each one shows up as a DT_NEEDED
## entry that resolves to the catalog's build. Every backend is named
## explicitly ON or OFF; none is left to auto-detection. Upstream silently
## drops a backend whose dependency is missing, so the build appends a check
## (`cmake/repro_required_features.cmake`) that fails configure when a
## backend this recipe asks for did not configure. `CMAKE_IGNORE_PREFIX_PATH`
## keeps CMake's `find_*` probes out of the host's `/usr`, so a host copy of
## a library can never stand in for the catalog's.
##
## Backends ON (all have catalog recipes): X11 (with the XDBE, XShape, XSync
## and XRandR extensions), ALSA, libudev (eudev), HIDAPI over libusb, OpenGL
## and OpenGL ES (libglvnd), Vulkan (no build dependency) and the system
## tray (no build dependency).
##
## Backends OFF, where Nixpkgs turns them on:
##
## * PulseAudio and PipeWire. PulseAudio and PipeWire servers both serve ALSA
##   clients; native backends would add the `pulseaudio` closure (glib2,
##   gettext, libsndfile, ...) and the `pipewire` closure (systemd). Open for
##   the catalog's owners.
## * Wayland and KMSDRM: the catalog's libxkbcommon and mesa (gbm) need
##   wayland-protocols, which has no source recipe yet.
## * D-Bus (screensaver inhibition, fcitx, portals): the catalog's dbus
##   needs systemd.
## * JACK, IBus and libdecor: the catalog has no recipes for them.
## * The XCursor, XInput2, XFixes, XScrnSaver and XTest extensions: the
##   catalog has no libXcursor, libXi, libXScrnSaver or libXtst. Without
##   them SDL uses core X11 cursors and core input.
##
## OFF as in Nixpkgs or upstream: sndio, OSS, liburing, fribidi, libthai,
## OpenVR, the Raspberry Pi, Rockchip and Vivante video drivers, the tests,
## the examples and the docs. libunwind is not probed for `SDL3_test`.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sdl3/package.nix` (3.4.20). Spack has
## no SDL3 package. Options mirrored from Nixpkgs, with its defaults: `x11`,
## `alsa`, `libudev`, `libusb`, `opengl`, `vulkan` and `tray`. Nixpkgs'
## `pulseaudio`, `pipewire`, `wayland`, `drm`, `dbus`, `jack`, `ibus`,
## `libdecor` and `sndio` are not mirrored: their dependencies are not
## declared here (see above), so they stay OFF. Not taken from Nixpkgs: its
## patches that hard-code store paths for dlopen()ed libraries (libGL,
## libvulkan, libdbus) and zenity, which the composed system serves from
## `/usr`.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl3Version* = "3.4.22"
  Sdl3SourceUrl* =
    "https://www.libsdl.org/release/SDL3-" & Sdl3Version & ".tar.gz"
  Sdl3SourceHash* =
    "60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427"
  Sdl3SourceRepository* = "https://github.com/libsdl-org/SDL"
  ## CMake probes never look in the host's system prefixes.
  SdlHostIsolation* = "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt"
  Sdl3CmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    SdlHostIsolation,
    "SDL_SHARED=ON",
    "SDL_STATIC=OFF",
    "SDL_TEST_LIBRARY=ON",
    "SDL_TESTS=OFF",
    "SDL_INSTALL_TESTS=OFF",
    "SDL_EXAMPLES=OFF",
    "SDL_INSTALL_DOCS=OFF",
    "SDL_INSTALL_CPACK=OFF",
    "SDL_CCACHE=OFF",
    "SDL_UNIX_CONSOLE_BUILD=OFF",
    "SDL_DEPS_SHARED=OFF",
    "SDL_PULSEAUDIO=OFF",
    "SDL_PIPEWIRE=OFF",
    "SDL_JACK=OFF",
    "SDL_SNDIO=OFF",
    "SDL_OSS=OFF",
    "SDL_WAYLAND=OFF",
    "SDL_WAYLAND_LIBDECOR=OFF",
    "SDL_KMSDRM=OFF",
    "SDL_DBUS=OFF",
    "SDL_IBUS=OFF",
    "SDL_LIBURING=OFF",
    "SDL_FRIBIDI=OFF",
    "SDL_LIBTHAI=OFF",
    "SDL_OPENVR=OFF",
    "SDL_RPI=OFF",
    "SDL_ROCKCHIP=OFF",
    "SDL_VIVANTE=OFF",
    "SDL_X11_XCURSOR=OFF",
    "SDL_X11_XINPUT=OFF",
    "SDL_X11_XFIXES=OFF",
    "SDL_X11_XSCRNSAVER=OFF",
    "SDL_X11_XTEST=OFF",
    "LIBC_HAS_WORKING_LIBUNWIND=OFF",
    "LIBUNWIND_HAS_WORKINGLIBUNWIND=OFF",
    "PC_LIBUNWIND_HAS_WORKING_LIBUNWIND=OFF",
  ]
  Sdl3RequiredFeaturesFile* = "cmake/repro_required_features.cmake"
  Sdl3SrcPatches* = [
    # Fail configure when a backend asked for did not configure: upstream
    # drops it silently when its dependency is missing.
    "printf '%s\\n' " &
      "'foreach(feature IN LISTS REPRO_REQUIRED_FEATURES)' " &
      "'  if(NOT HAVE_${feature})' " &
      "'    message(FATAL_ERROR \"SDL feature ${feature} was requested " &
      "but did not configure: its dependency is missing\")' " &
      "'  endif()' 'endforeach()' > src/" & Sdl3RequiredFeaturesFile,
    "grep -q repro_required_features src/CMakeLists.txt || " &
      "printf '%s\\n' 'include(" & Sdl3RequiredFeaturesFile & ")' " &
      ">> src/CMakeLists.txt",
  ]
  Sdl3NativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "grep",
  ]
  Sdl3BuildDeps* = [
    "alsa-lib",
    "libx11",
    "libxext",
    "libxrandr",
    "libxrender",
    "xorgproto",
    "eudev",
    "libusb",
    "libglvnd",
  ]
  Sdl3RuntimeDeps* = [
    "alsa-lib",
    "libx11",
    "libxext",
    "libxrandr",
    "libxrender",
    "eudev",
    "libusb",
    "libglvnd",
  ]

proc onOff(enabled: bool): string =
  if enabled: "ON" else: "OFF"

proc sdl3FeatureOptions*(x11, alsa, libudev, libusb, opengl, vulkan,
                         tray: bool): seq[string] =
  ## The cache entries for the mirrored options, plus the list of features
  ## the configure check requires.
  var required: seq[string] = @[]
  result.add("SDL_X11=" & onOff(x11))
  for ext in ["XDBE", "XSHAPE", "XSYNC", "XRANDR"]:
    result.add("SDL_X11_" & ext & "=" & onOff(x11))
  if x11:
    required.add(["X11", "X11_XDBE", "X11_XSHAPE", "X11_XSYNC",
      "X11_XRANDR"])
  result.add("SDL_ALSA=" & onOff(alsa))
  if alsa:
    required.add("ALSA")
  result.add("SDL_LIBUDEV=" & onOff(libudev))
  if libudev:
    required.add("LIBUDEV")
  result.add("SDL_HIDAPI_LIBUSB=" & onOff(libusb))
  if libusb:
    required.add("HIDAPI_LIBUSB")
  result.add("SDL_OPENGL=" & onOff(opengl))
  result.add("SDL_OPENGLES=" & onOff(opengl))
  if opengl:
    required.add(["OPENGL", "OPENGLES"])
    if x11:
      required.add("OPENGL_GLX")
  result.add("SDL_VULKAN=" & onOff(vulkan))
  result.add("SDL_RENDER_VULKAN=" & onOff(vulkan))
  if vulkan:
    required.add(["VULKAN", "RENDER_VULKAN"])
  result.add("SDL_TRAY=" & onOff(tray))
  if tray:
    required.add("SDL_TRAY")
  result.add("REPRO_REQUIRED_FEATURES=" & required.join(";"))

package sdl3Source:
  versions:
    "3.4.22":
      sourceRevision = "release-" & Sdl3Version
      sourceUrl = Sdl3SourceUrl
      sourceRepository = Sdl3SourceRepository

  fetch:
    url: Sdl3SourceUrl
    sha256: Sdl3SourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.23"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    ## Adds the configure check for requested backends.
    "grep"

  buildDeps:
    "alsa-lib"
    "libx11"
    "libxext"
    "libxrandr"
    "libxrender"
    "xorgproto"
    "eudev"
    "libusb"
    "libglvnd"

  config:
    ## Nixpkgs `x11Support`: the X11 video driver.
    x11: bool = true
    ## Nixpkgs `alsaSupport`: the ALSA audio backend.
    alsa: bool = true
    ## Nixpkgs `libudevSupport`: device discovery and hotplug through udev.
    libudev: bool = true
    ## Nixpkgs `libusbSupport`: HIDAPI controller drivers over libusb.
    libusb: bool = true
    ## Nixpkgs `openglSupport`: OpenGL and OpenGL ES contexts.
    opengl: bool = true
    ## Nixpkgs `vulkanSupport`: Vulkan surfaces and the Vulkan renderer.
    vulkan: bool = true
    ## Nixpkgs `traySupport`: the system tray API.
    tray: bool = true

  library sdl3:
    ## `libSDL3.so.0` and `libSDL3_test.a`, with the `SDL3/` headers,
    ## `sdl3.pc` and the `SDL3` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("sdl3Source")
    try:
      let options = @Sdl3CmakeOptions & sdl3FeatureOptions(
        x11 = readConfigurable[bool]("package.sdl3Source.x11"),
        alsa = readConfigurable[bool]("package.sdl3Source.alsa"),
        libudev = readConfigurable[bool]("package.sdl3Source.libudev"),
        libusb = readConfigurable[bool]("package.sdl3Source.libusb"),
        opengl = readConfigurable[bool]("package.sdl3Source.opengl"),
        vulkan = readConfigurable[bool]("package.sdl3Source.vulkan"),
        tray = readConfigurable[bool]("package.sdl3Source.tray"))
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = options,
        allowSourceWrites = true,
        srcPatches = @Sdl3SrcPatches)
      discard pkg.library("sdl3")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "alsa-lib"
    "libx11"
    "libxext"
    "libxrandr"
    "libxrender"
    "eudev"
    "libusb"
    ## libGL, libEGL and libGLES are loaded at run time.
    "libglvnd"
