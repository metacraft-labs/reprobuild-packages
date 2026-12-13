## SDL3 built from its upstream release.
##
## SDL (Simple DirectMedia Layer) 3 gives games and multimedia programs one
## portable API for windows, rendering, audio, input, haptics, cameras and
## timers. Programs written for SDL 2 reach it through `sdl2-compat`, which
## loads `libSDL3.so.0` at run time.
##
## Source: the release archive `SDL3-3.4.22.tar.gz` from libsdl.org.
## Upstream publishes no checksum file; the archive's detached OpenPGP
## signature (`.sig`) carries two signatures by Sam Lantinga, and both verify
## (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377 A776 3BE6 and RSA key
## 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B). The SHA-256 below is
## that of the verified archive.
##
## License: zlib.
##
## Verification: built from this recipe with `repro build` on Linux x86_64
## (path-provisioned host tools: GCC 13.3, CMake 3.28.3, Ninja 1.11.1; the
## catalog's alsa-lib, libX11 and its extensions, xorgproto, eudev, libusb
## and libglvnd built from source). `tests/verify_sdl3.py` then compiled a C
## program against the install through pkg-config and through CMake's
## `find_package(SDL3)`. On SDL's dummy drivers it opened a window and a
## software renderer, read back the pixel it drew and queued a tone; under
## Xvfb it did the same on the X11 driver and loaded libGL through
## libglvnd, whose GL driver was the host's Mesa. libSDL3, the libraries it
## links and the libglvnd libraries it loaded came from the catalog's
## installs, libSDL3 links libX11, libXext, libXrandr, libasound and
## libusb, the CMake cache names no host header or library, and the
## compile, the start, pkg-config and `find_package(SDL3)` fail with the
## header, the library or the prefix withheld. The contract tests check the
## fetch, the dependencies, the options and the configure check.
##
## Build: upstream's CMake project, as the catalog's other CMake libraries
## are built (Ninja, a release build, `lib/` for the libraries): the shared
## library and the `SDL3_test` archive, as Nixpkgs. A dependency SDL can
## either link or load by soname is linked (`SDL_DEPS_SHARED=OFF`, as
## Nixpkgs), so libX11 and its extensions, libasound and libusb are DT_NEEDED
## entries that resolve to the catalog's builds. SDL always loads libudev,
## libGL/libEGL and the Vulkan loader by soname at run time; it compiles
## against its own copies of the EGL, OpenGL ES and Vulkan headers, and
## against libglvnd's for desktop OpenGL and GLX. `CMAKE_IGNORE_PREFIX_PATH`
## keeps CMake's `find_*` probes out of the host's `/usr`, so a host copy of
## a library cannot stand in for the catalog's; libunwind, which only the
## `SDL3_test` archive would use, is not probed.
##
## Every backend is named ON or OFF; none is left to auto-detection.
## Upstream stops configure when a requested X11 extension is missing, and
## when there is neither X11 nor Wayland (unless the build is declared
## console-only, which this recipe does exactly when `x11` is off), but it
## silently goes without ALSA, libudev, HIDAPI over libusb, OpenGL and GLX
## when their checks fail. So the build appends a check
## (`cmake/repro_required_features.cmake`) that fails configure when any
## backend this recipe asks for did not configure.
##
## Backends ON (each one's dependency has a catalog recipe, or there is
## none): X11 with the XDBE, XShape, XSync and XRandR extensions, ALSA,
## libudev (eudev), HIDAPI over libusb, OpenGL with GLX (libglvnd), OpenGL ES
## and EGL, Vulkan, and the system tray (it loads GTK and an AppIndicator
## library at run time and needs nothing to build).
##
## Backends OFF, where Nixpkgs turns them on:
##
## * PulseAudio and PipeWire. PulseAudio and PipeWire servers both serve
##   ALSA clients; the native backends would add the catalog's `pulseaudio`
##   (glib2, libsndfile) and `pipewire` (dbus and systemd) closures. The
##   catalog cannot yet make a dependency follow a configurable, so an
##   option for them would add those closures to every build, on or off.
## * Wayland and KMSDRM: the catalog's libxkbcommon and mesa (gbm) need
##   wayland-protocols, which has no source recipe yet.
## * D-Bus (screensaver inhibition, IME through fcitx, portals): the
##   catalog's dbus needs systemd. Same reason as PulseAudio.
## * JACK, IBus and libdecor: the catalog has no recipes for them.
## * The XCursor, XInput2, XScrnSaver and XTest extensions: the catalog has
##   no libXcursor, libXi, libXScrnSaver or libXtst. XFixes is off too:
##   SDL builds its XFixes support (pointer barriers) only together with
##   XInput2's headers. Without them SDL uses core X11 cursors and input.
##
## OFF as in Nixpkgs or upstream: sndio, OSS, liburing, fribidi, libthai,
## OpenVR, the Raspberry Pi, Rockchip and Vivante video drivers, the tests,
## the examples and the docs.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sdl3/package.nix` (3.4.20). Spack has
## no SDL3 package. Options mirrored from Nixpkgs, with its Linux defaults:
## `x11`, `alsa`, `libudev`, `libusb`, `opengl`, `vulkan` and `tray`; as in
## Nixpkgs, `x11` off declares a console-only build. Nixpkgs' `pulseaudio`,
## `pipewire`, `wayland`, `drm`, `dbus`, `jack`, `ibus`, `libdecor` and
## `sndio` are not mirrored: their dependencies are not declared here (see
## above), so they stay OFF. Not taken from Nixpkgs: its patches that
## hard-code store paths for the libraries SDL loads at run time (libGL,
## libvulkan, libX11-xcb) and for zenity, which a composed system serves
## from its library path; its `SDL_TRAY_DUMMY` switch, for which the tray
## subsystem's own `SDL_TRAY` option stands in; and its installed tests.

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
  Sdl3CmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "SDL_SHARED=ON",
    "SDL_STATIC=OFF",
    "SDL_TEST_LIBRARY=ON",
    "SDL_TESTS=OFF",
    "SDL_INSTALL_TESTS=OFF",
    "SDL_EXAMPLES=OFF",
    "SDL_INSTALL_DOCS=OFF",
    "SDL_INSTALL_CPACK=OFF",
    "SDL_CCACHE=OFF",
    "SDL_DEPS_SHARED=OFF",
    "SDL_OPENGLES=ON",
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
    # The SDL3_test archive's optional libunwind backtraces: answered
    # here, so the probes never compile against a host libunwind.
    "LIBC_HAS_WORKING_LIBUNWIND=OFF",
    "LIBUNWIND_HAS_WORKINGLIBUNWIND=OFF",
    "PC_LIBUNWIND_HAS_WORKING_LIBUNWIND=OFF",
  ]
  Sdl3RequiredFeaturesFile* = "cmake/repro_required_features.cmake"
  Sdl3SrcPatches* = [
    # Fail configure when a backend asked for did not configure: upstream
    # drops several silently when their dependency is missing.
    "printf '%s\\n' " &
      "'foreach(feature IN LISTS REPRO_REQUIRED_FEATURES)' " &
      "'  if(NOT HAVE_${feature})' " &
      "'    message(FATAL_ERROR \"SDL backend ${feature} was requested " &
      "but did not configure: its dependency is missing\")' " &
      "'  endif()' 'endforeach()' > src/" & Sdl3RequiredFeaturesFile,
    "grep -q repro_required_features src/CMakeLists.txt || " &
      "printf '%s\\n' 'include(\"${CMAKE_CURRENT_SOURCE_DIR}/" &
      Sdl3RequiredFeaturesFile & "\")' >> src/CMakeLists.txt",
  ]
  Sdl3NativeBuildDeps* = [
    "cmake >=3.16",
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
    "libusb",
    "eudev",
    "libglvnd",
  ]

proc onOff(enabled: bool): string =
  if enabled: "ON" else: "OFF"

proc sdl3FeatureOptions*(x11, alsa, libudev, libusb, opengl, vulkan,
                         tray: bool): seq[string] =
  ## The cache entries for the mirrored options, and the backends the
  ## configure check then requires (`REPRO_REQUIRED_FEATURES`, each one
  ## named as upstream's `HAVE_<name>` variable).
  var required = @["OPENGLES"]
  result.add("SDL_X11=" & onOff(x11))
  for ext in ["XDBE", "XSHAPE", "XSYNC", "XRANDR"]:
    result.add("SDL_X11_" & ext & "=" & onOff(x11))
  # Wayland is off, so without X11 there is no windowing system: upstream
  # configures that only as a declared console-only build (as Nixpkgs).
  result.add("SDL_UNIX_CONSOLE_BUILD=" & onOff(not x11))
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
  if opengl:
    required.add("OPENGL")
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
    ## `cmake_minimum_required(VERSION 3.16...4.4)`.
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## The LibUSB find module asks pkg-config first.
    "pkg-config"
    ## Adds the configure check for requested backends.
    "grep"

  buildDeps:
    ## Declared whatever the options say: a dependency cannot follow a
    ## configurable yet.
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
    ## Nixpkgs `x11Support`: the X11 video driver. Off declares a
    ## console-only build, as Wayland is off.
    x11: bool = true
    ## Nixpkgs `alsaSupport`: the ALSA audio backend.
    alsa: bool = true
    ## Nixpkgs `libudevSupport`: device discovery and hotplug through udev.
    libudev: bool = true
    ## Nixpkgs `libusbSupport`: HIDAPI controller drivers over libusb.
    libusb: bool = true
    ## Nixpkgs `openglSupport`: desktop OpenGL contexts (and GLX with X11).
    opengl: bool = true
    ## Nixpkgs `vulkanSupport`: Vulkan surfaces and the Vulkan renderer.
    vulkan: bool = true
    ## Nixpkgs `traySupport`: the system tray API.
    tray: bool = true

  library libSDL3:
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
      discard pkg.library("libSDL3")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Linked: libasound, libX11 and its extensions, libusb.
    "alsa-lib"
    "libx11"
    "libxext"
    "libxrandr"
    "libxrender"
    "libusb"
    ## Loaded by soname at run time: libudev, and libGL, libEGL and
    ## libGLESv2.
    "eudev"
    "libglvnd"
