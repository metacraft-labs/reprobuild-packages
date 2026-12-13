## SDL2_net built from its upstream release.
##
## SDL2_net is a small cross-platform TCP/UDP networking library for SDL 2
## programs. Here it builds against `sdl2-compat`.
##
## Source: the release archive `SDL2_net-2.4.0.tar.gz` from libsdl.org (the
## GitHub release asset is byte-identical). Upstream publishes no checksum
## file; the archive carries detached OpenPGP signatures by Sam Lantinga,
## and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377 A776 3BE6
## and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B). The
## SHA-256 below is that of the verified archive.
##
## License: zlib.
## Verification: the contract tests check the fetch, the dependencies and the
## configure options. The SDL2 family check in
## `packages/source/sdl2-compat/tests` sends a UDP datagram to itself through
## a built copy.
##
## Built: `repro build packages/source/sdl2-net` with Nix-provisioned tools
## (`--tool-provisioning=nix`) and every catalog dependency from its own
## source build (`--tool-provisioning-for <dep>=from-source`), on x86_64
## Linux, 2026-12-13, exit 0. SDL2_net 2.4.0 against sdl2-compat.
## Output under `.repro/output/install/usr`: `lib/libSDL2_net-2.0.so.0.400.0`
## (SONAME `libSDL2_net-2.0.so.0`), `SDL2_net.pc`, `include/SDL2/SDL_net.h`.
## DT_NEEDED: libSDL2-2.0.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## library, shared only, without the sample programs.
## `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` makes a missing SDL2 fail configure, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's `find_*` searches out of the
## host's `/usr` (not the compiler's own default paths, nor pkg-config's;
## see the sdl3 recipe).
##
## Prior art: Nixpkgs `pkgs/by-name/sd/SDL2_net/package.nix` (2.4.0,
## autotools, SDL2 only). Spack has no SDL2_net package. Neither exposes a
## build option beyond the autotools `sdltest` check, so this recipe declares
## none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl2NetVersion* = "2.4.0"
  Sdl2NetSourceUrl* =
    "https://www.libsdl.org/projects/SDL_net/release/SDL2_net-" &
      Sdl2NetVersion & ".tar.gz"
  Sdl2NetSourceHash* =
    "9cbca2527feb3f1a622d48ba65cc7dee9b1e3f2c55ceafb7d7720bb058aafb30"
  Sdl2NetSourceRepository* = "https://github.com/libsdl-org/SDL_net"
  Sdl2NetCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON",
    "BUILD_SHARED_LIBS=ON",
    "SDL2NET_INSTALL=ON",
    "SDL2NET_SAMPLES=OFF",
  ]
  Sdl2NetNativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
  ]

package sdl2NetSource:
  versions:
    "2.4.0":
      sourceRevision = "release-" & Sdl2NetVersion
      sourceUrl = Sdl2NetSourceUrl
      sourceRepository = Sdl2NetSourceRepository

  fetch:
    url: Sdl2NetSourceUrl
    sha256: Sdl2NetSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.23"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    "sdl2-compat >=2.30"

  config:
    discard

  library libSDL2_net:
    ## `libSDL2_net-2.0.so.0`, with `SDL2/SDL_net.h`, `SDL2_net.pc` and the
    ## `SDL2_net` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("sdl2NetSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @Sdl2NetCmakeOptions)
      discard pkg.library("libSDL2_net")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sdl2-compat >=2.30"
