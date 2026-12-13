## SDL2_ttf built from its upstream release.
##
## SDL2_ttf renders TrueType and OpenType text into SDL 2 surfaces through
## FreeType. Neverball draws its menus and HUD with it. Here it builds
## against `sdl2-compat`.
##
## Source: the release archive `SDL2_ttf-2.24.0.tar.gz` from libsdl.org.
## Upstream publishes no checksum file; the archive's detached OpenPGP
## signature (`.sig`) is Sam Lantinga's, and it verifies (DSA key 1528 635D
## 8053 A57F 77D1 E086 30A5 9377 A776 3BE6; unlike the SDL3 and sdl2-compat
## archives, this one carries no signature by his RSA key). The SHA-256 below
## is that of the verified archive.
##
## License: zlib.
##
## Verification: built from this recipe with `repro build` on Linux x86_64
## (path-provisioned host tools: GCC 13.3, CMake 3.28.3, Ninja 1.11.1; the
## catalog's sdl2-compat, SDL3 and FreeType built from source).
## `tests/verify_sdl2_family.py` in sdl2-compat's recipe then compiled a C
## program against the installs through pkg-config and CMake's
## `find_package(SDL2_ttf)`. On SDL's dummy drivers and under Xvfb it
## reported SDL2_ttf at this version, the catalog's FreeType and no
## HarfBuzz, and rendered a line of text in a host TrueType font.
## libSDL2_ttf and libfreetype came from the catalog's installs, and the
## CMake cache names no host header or library and records the catalog's
## FreeType. The catalog's FreeType links the zlib and libpng that its
## configure probes find, which here were the host's. The contract tests
## check the fetch, the dependencies and the options.
##
## Build: upstream's CMake project, as the catalog's other CMake libraries
## are built (Ninja, a release build, `lib/` for the library), shared only,
## without the sample programs. FreeType comes from the catalog
## (`SDL2TTF_VENDORED=OFF`), never from the copy in the archive.
## `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` makes a missing SDL2 package fail
## configure instead of falling back to upstream's private find module, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's probes out of the host's `/usr`,
## where FindFreetype would otherwise find a host FreeType.
##
## HarfBuzz text shaping is off (`SDL2TTF_HARFBUZZ=OFF`), as upstream's CMake
## default and Spack have it. Nixpkgs builds with upstream's autotools
## scripts, where HarfBuzz defaults to on; the catalog's harfbuzz pulls in
## glib2 and gobject-introspection, and Neverball, the catalog's consumer,
## renders Latin text that needs no shaping. A consumer that needs
## complex-script shaping would turn it on.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/SDL2_ttf/package.nix` (2.24.0,
## autotools, with FreeType and HarfBuzz) and Spack
## `repos/spack_repo/builtin/packages/sdl2_ttf/package.py` in
## spack/spack-packages (2.20.2, CMake, SDL2 and FreeType only). Neither
## exposes a build option beyond Nixpkgs' autotools `sdltest` check, so this
## recipe declares none. Neither applies a patch.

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
    "cmake >=3.22",
    "ninja >=1.10",
    "gcc >=11",
  ]
  Sdl2TtfBuildDeps* = [
    "sdl2-compat >=2.30",
    "freetype >=2.10",
  ]
  Sdl2TtfRuntimeDeps* = [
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
    ## Upstream declares `cmake_minimum_required(VERSION 3.16)`;
    ## `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` needs 3.22.
    "cmake >=3.22"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    ## The SDL2 API (upstream requires 2.0.10; the catalog's consumers ask
    ## for 2.30).
    "sdl2-compat >=2.30"
    "freetype >=2.10"

  library libSDL2_ttf:
    ## `libSDL2_ttf-2.0.so.0`, `SDL2/SDL_ttf.h`, `SDL2_ttf.pc` and the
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
    ## `libSDL2_ttf-2.0.so.0` links `libSDL2-2.0.so.0` and `libfreetype`.
    "sdl2-compat >=2.30"
    "freetype >=2.10"
