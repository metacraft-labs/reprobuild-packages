## sdl2-compat built from its upstream release.
##
## sdl2-compat implements the SDL 2 API on top of SDL 3. Programs written
## for SDL 2 (Neverball, OpenTTD, ...) compile against its `SDL2/` headers
## and link `libSDL2-2.0.so.0`, which loads `libSDL3.so.0` at run time and
## forwards every call to it. It is the SDL 2 that Nixpkgs, Fedora and Arch
## ship.
##
## Source: the release archive `sdl2-compat-2.32.76.tar.gz` from
## libsdl.org. Upstream publishes no checksum file; the archive's detached
## OpenPGP signature (`.sig`) carries two signatures by Sam Lantinga, and
## both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377 A776 3BE6
## and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B). The
## SHA-256 below is that of the verified archive.
##
## License: zlib.
##
## Verification: built from this recipe with `repro build` on Linux x86_64
## (path-provisioned host tools: GCC 13.3, CMake 3.28.3, Ninja 1.11.1; the
## catalog's SDL3, libX11 and xorgproto built from source).
## `tests/verify_sdl2_family.py`, which checks it with SDL2_ttf, then
## compiled a C program against the installs through pkg-config and
## through CMake's `find_package(SDL2)` and `find_package(SDL2_ttf)`. On
## SDL's dummy drivers it reported the SDL2 API at this version, filled a
## window, queued a tone and rendered text; under Xvfb it did the same on
## the X11 driver. libSDL2, the libSDL3 it opened and SDL3's X11, ALSA,
## libudev, libusb and libglvnd libraries came from the catalog's installs
## (the GL driver libglvnd loaded was the host's Mesa), the CMake cache
## names no host header or library, and the compile, pkg-config, the start
## and `find_package(SDL2)` fail with `SDL.h`, the `.pc` files, libSDL3 or
## the prefixes withheld. The contract tests check the fetch, the
## dependencies, the options and `sdl2.pc`.
##
## Build: upstream's CMake project, as the catalog's other CMake libraries
## are built (Ninja, a release build, `lib/` for the libraries). SDL3 is
## needed at build time for its headers only (3.4 or later, for
## `SDL_dlopennote.h`); `CMAKE_REQUIRE_FIND_PACKAGE_SDL3` makes a missing
## SDL3 package fail configure instead of falling back to a bare header
## search, and `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's probes out of the
## host's `/usr`. At run time the library opens `libSDL3.so.0` by soname and
## refuses an SDL3 older than 3.2.12. The X11 headers serve `SDL_syswm.h`
## (FindX11 also wants libX11 itself); nothing links libX11. The test
## programs are not built (they need OpenGL), and neither is a static
## `libSDL2.a` (upstream's default).
##
## `sdl2.pc` is installed beside `sdl2-compat.pc`: SDL 2 programs ask
## pkg-config for `sdl2` (Neverball's Makefile, and `SDL2_ttf.pc`'s
## `Requires: sdl2`), and the freedesktop pkg-config, which is the stdlib's
## `pkg-config` tool, does not resolve the `Provides: sdl2` line
## `sdl2-compat.pc` carries (pkgconf does). Nixpkgs installs the same file
## as a symlink.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sdl2-compat/package.nix` (2.32.74,
## with SDL3 built without tray support to keep GTK out of its closure;
## this SDL3's tray loads GTK only at run time). Its `find-headers.patch`
## serves Nixpkgs' `SDL2_PATH` setup hook and does not apply here, and its
## `CMAKE_INSTALL_RPATH` names SDL3's store path, which is specific to its
## store layout. Spack has no sdl2-compat package (its `sdl2` builds SDL 2
## itself). Option mirrored: `x11` (Nixpkgs `x11Support`, on by default on
## Linux; upstream `SDL2COMPAT_X11`).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl2CompatVersion* = "2.32.76"
  Sdl2CompatSourceUrl* =
    "https://www.libsdl.org/release/sdl2-compat-" & Sdl2CompatVersion &
      ".tar.gz"
  Sdl2CompatSourceHash* =
    "36494b2094f0db24abdc8881c00ac584dc2e2b610d32cb2ffcd6aeac61eea936"
  Sdl2CompatSourceRepository* = "https://github.com/libsdl-org/sdl2-compat"
  Sdl2CompatCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "CMAKE_REQUIRE_FIND_PACKAGE_SDL3=ON",
    "SDL2COMPAT_TESTS=OFF",
    "SDL2COMPAT_INSTALL=ON",
    "SDL2COMPAT_INSTALL_CPACK=OFF",
    "SDL2COMPAT_STATIC=OFF",
  ]
  Sdl2CompatSrcPatches* = [
    # Install `sdl2.pc` beside `sdl2-compat.pc` (Nixpkgs' symlink).
    "grep -q 'RENAME sdl2.pc' src/CMakeLists.txt || printf '%s\\n' " &
      "'install(FILES \"${CMAKE_CURRENT_BINARY_DIR}/sdl2-compat.pc\" " &
      "DESTINATION \"${CMAKE_INSTALL_LIBDIR}/pkgconfig\" RENAME sdl2.pc)' " &
      ">> src/CMakeLists.txt",
  ]
  Sdl2CompatNativeBuildDeps* = [
    "cmake >=3.22",
    "ninja >=1.10",
    "gcc >=11",
    "grep",
  ]
  Sdl2CompatBuildDeps* = [
    "sdl3 >=3.4.0",
    "libx11",
    "xorgproto",
  ]
  Sdl2CompatRuntimeDeps* = [
    "sdl3 >=3.2.12",
  ]

proc sdl2CompatFeatureOptions*(x11: bool): seq[string] =
  @["SDL2COMPAT_X11=" & (if x11: "ON" else: "OFF")]

package sdl2CompatSource:
  versions:
    "2.32.76":
      sourceRevision = "release-" & Sdl2CompatVersion
      sourceUrl = Sdl2CompatSourceUrl
      sourceRepository = Sdl2CompatSourceRepository

  fetch:
    url: Sdl2CompatSourceUrl
    sha256: Sdl2CompatSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Upstream declares `cmake_minimum_required(VERSION 3.0...4.1)`;
    ## `CMAKE_REQUIRE_FIND_PACKAGE_SDL3` needs 3.22.
    "cmake >=3.22"
    "ninja >=1.10"
    "gcc >=11"
    ## Adds the `sdl2.pc` install rule once.
    "grep"

  buildDeps:
    ## SDL3's headers (3.4 or later: `SDL_dlopennote.h`).
    "sdl3 >=3.4.0"
    ## X11 headers for `SDL_syswm.h`; FindX11 also wants libX11 itself.
    ## Declared whatever `x11` says: a dependency cannot follow a
    ## configurable yet.
    "libx11"
    "xorgproto"

  config:
    ## Nixpkgs `x11Support` (upstream `SDL2COMPAT_X11`): X11 window
    ## information through `SDL_GetWindowWMInfo`.
    x11: bool = true

  library libSDL2:
    ## `libSDL2-2.0.so.0`, `libSDL2main.a` and `libSDL2_test.a`, with the
    ## `SDL2/` headers, `sdl2.pc` and `sdl2-compat.pc`, `sdl2-config` and
    ## the `SDL2` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("sdl2CompatSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @Sdl2CompatCmakeOptions & sdl2CompatFeatureOptions(
          readConfigurable[bool]("package.sdl2CompatSource.x11")),
        allowSourceWrites = true,
        srcPatches = @Sdl2CompatSrcPatches)
      discard pkg.library("libSDL2")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## Loaded by soname at run time; every SDL 2 call is forwarded to it.
    "sdl3 >=3.2.12"
