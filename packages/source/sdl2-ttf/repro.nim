## SDL2_ttf built from its upstream release.
##
## SDL2_ttf renders TrueType and OpenType text into SDL 2 surfaces through
## FreeType. Neverball draws its menus and HUD with it. Here it builds
## against `sdl2-compat`.
##
## Source: the release archive `SDL2_ttf-2.24.0.tar.gz` from libsdl.org (the
## GitHub release asset is byte-identical). Upstream publishes no checksum
## file; the archive carries detached OpenPGP signatures by Sam Lantinga,
## and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377 A776 3BE6
## and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B). The
## SHA-256 below is that of the verified archive.
##
## License: zlib.
## Verification: the contract tests check the fetch, the dependencies and the
## configure options. The SDL2 family check in
## `packages/source/sdl2-compat/tests` initialises a built copy and checks the
## FreeType it reports.
##
## Built: `repro build packages/source/sdl2-ttf` with Nix-provisioned tools
## (`--tool-provisioning=nix`) and every catalog dependency from its own
## source build (`--tool-provisioning-for <dep>=from-source`), on x86_64
## Linux, 2026-12-13, exit 0. SDL2_ttf 2.24.0 against sdl2-compat and the
## catalog's freetype.
## Output under `.repro/output/install/usr`:
## `lib/libSDL2_ttf-2.0.so.0.2400.0` (SONAME `libSDL2_ttf-2.0.so.0`),
## `SDL2_ttf.pc`, `include/SDL2/SDL_ttf.h`.
## DT_NEEDED: libSDL2-2.0, libfreetype.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## library, shared only, without the sample programs. FreeType comes from
## the catalog (`SDL2TTF_VENDORED=OFF`), never from the copy in the archive.
## `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` makes a missing SDL2 fail configure, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's `find_*` searches out of the
## host's `/usr`, where FindFreetype would otherwise find a host FreeType
## (it does not cover the compiler's own default paths; see the sdl3
## recipe).
##
## HarfBuzz text shaping is off (`SDL2TTF_HARFBUZZ=OFF`), as upstream's
## default and Spack have it. Nixpkgs links HarfBuzz; the catalog's harfbuzz
## pulls in glib2 and gobject-introspection, and Neverball, the catalog's
## consumer, renders Latin text that needs no shaping. Open for the catalog's
## owners.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/SDL2_ttf/package.nix` (2.24.0,
## autotools, with FreeType and HarfBuzz) and Spack
## `repos/spack_repo/builtin/packages/sdl2_ttf/package.py` (2.20.2, CMake,
## SDL2 and FreeType only). Neither exposes a build option beyond Nixpkgs'
## autotools `sdltest` check, so this recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl2TtfVersion* = "2.24.0"
  Sdl2TtfSourceUrl* =
    "https://www.libsdl.org/projects/SDL_ttf/release/SDL2_ttf-" &
      Sdl2TtfVersion & ".tar.gz"
  Sdl2TtfSourceHash* =
    "0b2bf1e7b6568adbdbc9bb924643f79d9dedafe061fa1ed687d1d9ac4e453bfd"
  Sdl2TtfSourceRepository* = "https://github.com/libsdl-org/SDL_ttf"
  Sdl2TtfCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON",
    "BUILD_SHARED_LIBS=ON",
    "SDL2TTF_INSTALL=ON",
    "SDL2TTF_VENDORED=OFF",
    "SDL2TTF_HARFBUZZ=OFF",
    "SDL2TTF_SAMPLES=OFF",
  ]
  Sdl2TtfNativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
  ]
  Sdl2TtfBuildDeps* = [
    "sdl2-compat >=2.30",
    "freetype >=2.10",
  ]

package sdl2TtfSource:
  versions:
    "2.24.0":
      sourceRevision = "release-" & Sdl2TtfVersion
      sourceUrl = Sdl2TtfSourceUrl
      sourceRepository = Sdl2TtfSourceRepository

  fetch:
    url: Sdl2TtfSourceUrl
    sha256: Sdl2TtfSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.23"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    "sdl2-compat >=2.30"
    "freetype >=2.10"

  config:
    discard

  library libSDL2_ttf:
    ## `libSDL2_ttf-2.0.so.0`, with `SDL2/SDL_ttf.h`, `SDL2_ttf.pc` and the
    ## `SDL2_ttf` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("sdl2TtfSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @Sdl2TtfCmakeOptions)
      discard pkg.library("libSDL2_ttf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sdl2-compat >=2.30"
    "freetype >=2.10"
