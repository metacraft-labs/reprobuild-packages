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
## Built: `repro build packages/source/sdl3` with Nix-provisioned tools
## (`--tool-provisioning=nix`) and every catalog dependency from its own
## source build (`--tool-provisioning-for <dep>=from-source`), on x86_64
## Linux, 2026-12-13, exit 0. SDL 3.4.22 against the catalog's wayland
## 1.25.0, libxkbcommon, mesa 24.0.9 (EGL/GLES), alsa-lib,
## libX11/Xext/Xrandr/Xrender, eudev and libusb; configure passed the
## required-feature check (WAYLAND, OPENGL_EGL, OPENGL, OPENGLES, X11 with
## its extensions, ALSA, LIBUDEV, HIDAPI_LIBUSB, VULKAN, SDL_TRAY), and
## HAVE_OPENGL_GLX is unset.
## Output under `.repro/output/install/usr`: `lib/libSDL3.so.0.4.22` (SONAME
## `libSDL3.so.0`), `lib/libSDL3_test.a`, `lib/pkgconfig/sdl3.pc`,
## `lib/cmake/SDL3`, `include/SDL3`.
## DT_NEEDED: libasound, libX11, libXext, libXrandr, libXrender, libusb-1.0,
## libwayland-egl, libwayland-client, libwayland-cursor, libEGL,
## libxkbcommon.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## libraries, the shared library plus the `SDL3_test` archive (as Nixpkgs).
## Dependencies are linked rather than loaded by soname at run time
## (`SDL_DEPS_SHARED=OFF`, as Nixpkgs), so each one shows up as a DT_NEEDED
## entry that resolves to the catalog's build. Every backend is named
## explicitly ON or OFF; none is left to auto-detection. Upstream silently
## drops a backend whose dependency is missing, so the build appends a check
## (`cmake/repro_required_features.cmake`) that fails configure when a
## backend this recipe asks for did not configure. A second source edit
## lets SDL 3.4.22 build against the catalog's libwayland 1.25: its two
## `wl_fixes.ack_global_remove` calls (protocol version 2, libwayland 1.26)
## are compiled only when the protocol header in use declares that request.
## Without it the build fails, because the installed `wayland-client.h`
## pulls in libwayland's own protocol header ahead of the copy SDL
## generates.
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's `find_*` and `find_package`
## searches out of the host's `/usr`. It does not cover the compiler's own
## default include and library paths, which SDL's header probes
## (`check_c_source_compiles`) and the link step still see, so a build with
## a host compiler (path mode) can still pick up a host header; the
## required-feature check and the family check's cache scan narrow that
## down but do not rule it out.
##
## Video: Wayland is the primary video driver, as the catalog's desktop is
## a Wayland session. SDL generates its Wayland protocol code with
## `wayland-scanner` from the XML files it bundles (`wayland-protocols/` in
## the archive); `wayland-protocols`, which the stdlib provides, is declared
## as for the catalog's other Wayland clients but not read. It links
## `wayland-client`, `wayland-egl`, `wayland-cursor`, `xkbcommon` and `egl`.
## libdecor is off (no recipe), so windows get decorations only from
## compositors that draw them server-side (xdg-decoration). X11 stays on for
## XWayland and X servers, but gets no GL or GLES there (below). SDL 3.4.22
## tries X11 before Wayland when the compositor lacks `wp_fifo_manager_v1`
## (`src/video/SDL_video.c`, `Wayland_IsPreferred`), so in a session that
## runs XWayland a program needs `SDL_VIDEO_DRIVER=wayland` to get GL;
## without XWayland the X11 driver cannot connect and SDL uses Wayland.
##
## GL: EGL, OpenGL ES 2 and the desktop OpenGL headers come from the
## catalog's mesa (`platforms=wayland`, `egl=enabled`, `gles2=enabled`,
## `glx=disabled`, no libglvnd). On Wayland SDL creates GLES contexts
## through mesa's `libEGL`/`libGLESv2`. Desktop OpenGL contexts need
## `libGL.so.1` or `libOpenGL.so.0` at run time, which that mesa does not
## build. On the X11 driver there is no GL or GLES at all: that mesa has no
## GLX, and its EGL has no X11 platform. SDL programs that need desktop GL
## get it once mesa builds libGL (GLX or libglvnd). Vulkan has no build
## dependency.
##
## Decision (owner ruling on the review of this recipe): SDL3 is built
## with the Wayland backend and EGL/GLES from the catalog's mesa; X11 stays
## optional; GLX is not enabled in mesa in this change. Reason: the
## catalog's mesa is Wayland-only with GLX disabled, so an X11/GLX-only
## SDL3 would have no working GL; GL comes only through EGL on Wayland,
## and the X11 driver (XWayland included) gets none. The README's
## "Graphics stack" section records the same choice.
##
## Backends ON: Wayland, X11 (with the XDBE, XShape, XSync and XRandR
## extensions), ALSA, libudev (eudev), HIDAPI over libusb, EGL, OpenGL and
## OpenGL ES headers (mesa), Vulkan and the system tray.
##
## Backends OFF, where Nixpkgs turns them on:
##
## * PulseAudio and PipeWire. PulseAudio and PipeWire servers both serve ALSA
##   clients; native backends would add the `pulseaudio` closure (glib2,
##   gettext, libsndfile, ...) and the `pipewire` closure (systemd). Open for
##   the catalog's owners.
## * KMSDRM (fullscreen on a text console, without a compositor): not needed
##   on the Wayland desktop; libdrm and mesa's gbm could serve it later.
## * libdecor (client-side decorations): the catalog has no recipe.
## * D-Bus (screensaver inhibition, fcitx, portals): the catalog's dbus
##   needs systemd.
## * JACK and IBus: the catalog has no recipes for them.
## * The XCursor, XInput2, XFixes, XScrnSaver and XTest extensions: the
##   catalog has no libXcursor, libXi, libXScrnSaver or libXtst. Without
##   them SDL uses core X11 cursors and core input under X11.
##
## OFF as in Nixpkgs or upstream: sndio, OSS, liburing, fribidi, libthai,
## OpenVR, the Raspberry Pi, Rockchip and Vivante video drivers, the tests,
## the examples and the docs. libunwind is not probed for `SDL3_test`.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sdl3/package.nix` (3.4.20). Spack has
## no SDL3 package. Options mirrored from Nixpkgs, with its defaults:
## `wayland`, `x11`, `alsa`, `libudev`, `libusb`, `opengl`, `vulkan` and
## `tray`. Nixpkgs' `pulseaudio`, `pipewire`, `drm`, `dbus`, `jack`, `ibus`,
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
  ## CMake's find_* searches skip the host's system prefixes.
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
  Sdl3WaylandVideoFile* = "src/src/video/wayland/SDL_waylandvideo.c"
  Sdl3WlFixesGuard* = "WL_FIXES_ACK_GLOBAL_REMOVE_SINCE_VERSION"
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
    # Build against libwayland older than 1.26: call
    # wl_fixes.ack_global_remove only where the protocol header in use
    # declares it. The two call sites are rewritten once; the step fails
    # unless both are guarded afterwards.
    "grep -q '^#ifdef " & Sdl3WlFixesGuard & "' " & Sdl3WaylandVideoFile &
      " || { sed -i '/^    if (d->wl_fixes && " &
      "wl_fixes_get_version(d->wl_fixes) >= " & Sdl3WlFixesGuard &
      ") {$/{N;N;s/^/#ifdef " & Sdl3WlFixesGuard & "\\n/;" &
      "s/$/\\n#else\\n    (void)registry;\\n    (void)id;\\n#endif/}' " &
      Sdl3WaylandVideoFile & " && test \"$(grep -c '^#ifdef " &
      Sdl3WlFixesGuard & "' " & Sdl3WaylandVideoFile & ")\" -eq 2; }",
  ]
  Sdl3NativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "grep",
    "sed",
    "wayland-scanner",
  ]
  Sdl3BuildDeps* = [
    "wayland >=1.18",
    "wayland-protocols",
    "libxkbcommon >=0.5",
    "mesa",
    "alsa-lib",
    "libx11",
    "libxext",
    "libxrandr",
    "libxrender",
    "xorgproto",
    "eudev",
    "libusb",
  ]
  Sdl3RuntimeDeps* = [
    "wayland >=1.18",
    "libxkbcommon >=0.5",
    "mesa",
    "alsa-lib",
    "libx11",
    "libxext",
    "libxrandr",
    "libxrender",
    "eudev",
    "libusb",
  ]

proc onOff(enabled: bool): string =
  if enabled: "ON" else: "OFF"

proc sdl3FeatureOptions*(wayland, x11, alsa, libudev, libusb, opengl,
                         vulkan, tray: bool): seq[string] =
  ## The cache entries for the mirrored options, plus the list of features
  ## the configure check requires.
  var required: seq[string] = @[]
  result.add("SDL_WAYLAND=" & onOff(wayland))
  if wayland:
    required.add("WAYLAND")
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
    # EGL, the GL and GLES headers: mesa's. No GLX: that mesa has none.
    required.add(["OPENGL_EGL", "OPENGL", "OPENGLES"])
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
    ## Add the configure check for requested backends and guard the
    ## wl_fixes call sites.
    "grep"
    "sed"
    ## Generates the Wayland protocol code from SDL's bundled XML files.
    "wayland-scanner"

  buildDeps:
    ## wayland-client, wayland-egl and wayland-cursor.
    "wayland >=1.18"
    ## The protocol XML set (the stdlib's adapter). SDL 3.4.22 generates its
    ## protocol code from the copies it bundles, so this pins the set the
    ## rest of the catalog's Wayland stack builds against.
    "wayland-protocols"
    "libxkbcommon >=0.5"
    ## EGL, OpenGL ES 2 and the OpenGL headers.
    "mesa"
    "alsa-lib"
    "libx11"
    "libxext"
    "libxrandr"
    "libxrender"
    "xorgproto"
    "eudev"
    "libusb"

  config:
    ## Nixpkgs `waylandSupport`: the Wayland video driver.
    wayland: bool = true
    ## Nixpkgs `x11Support`: the X11 video driver.
    x11: bool = true
    ## Nixpkgs `alsaSupport`: the ALSA audio backend.
    alsa: bool = true
    ## Nixpkgs `libudevSupport`: device discovery and hotplug through udev.
    libudev: bool = true
    ## Nixpkgs `libusbSupport`: HIDAPI controller drivers over libusb.
    libusb: bool = true
    ## Nixpkgs `openglSupport`: EGL, OpenGL and OpenGL ES contexts.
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
        wayland = readConfigurable[bool]("package.sdl3Source.wayland"),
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
    "wayland >=1.18"
    "libxkbcommon >=0.5"
    ## libEGL is linked (through the wayland-egl/egl link set); libGLESv2
    ## is loaded at run time.
    "mesa"
    "alsa-lib"
    "libx11"
    "libxext"
    "libxrandr"
    "libxrender"
    "eudev"
    "libusb"
