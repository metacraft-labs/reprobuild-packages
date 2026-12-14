## sdl2-compat built from its upstream release.
##
## sdl2-compat implements the SDL 2 API on top of SDL 3. Programs written for
## SDL 2 (Neverball, OpenTTD, AntiMicroX, ...) compile against its `SDL2/`
## headers and link `libSDL2-2.0.so.0`, which loads `libSDL3.so.0` at run
## time and forwards every call to it. It is the SDL 2 that Nixpkgs, Fedora
## and Arch now ship.
##
## Source: the release archive `sdl2-compat-2.32.74.tar.gz` from libsdl.org
## (the GitHub release asset is byte-identical). Upstream publishes no
## checksum file; the archive carries detached OpenPGP signatures by Sam
## Lantinga, and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377
## A776 3BE6 and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B).
## The SHA-256 below is that of the verified archive.
##
## License: zlib.
## Verification: the contract tests check the fetch, the dependencies and the
## configure options. `tests/verify_sdl2_family.py` checks a built family: it
## compiles a C program against this install and the SDL2 add-ons, runs it on
## SDL's dummy video and audio drivers, and checks that `libSDL2-2.0.so.0` and
## `libSDL3.so.0` load from the catalog's builds; with the SDL headers
## withheld the compile must fail, and without SDL3 the program must fail to
## start.
##
## Built: `repro build packages/source/sdl2-compat` with Nix-provisioned
## tools (`--tool-provisioning=nix`) and every catalog dependency from its
## own source build (`--tool-provisioning-for <dep>=from-source`), on x86_64
## Linux, 2026-12-13, exit 0. sdl2-compat 2.32.74 against that SDL3.
## Output under `.repro/output/install/usr`: `lib/libSDL2-2.0.so.0.3200.74`
## (SONAME `libSDL2-2.0.so.0`, plus `libSDL2.so`), `libSDL2main.a`,
## `libSDL2_test.a`, `sdl2.pc`, `sdl2-compat.pc`, `bin/sdl2-config`,
## `include/SDL2`.
## DT_NEEDED: libdl and libc only; SDL3 is loaded at run time.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## libraries. SDL3 is needed at build time for its headers only (the
## library is dlopen()ed); `CMAKE_REQUIRE_FIND_PACKAGE_SDL3` makes a missing
## SDL3 fail configure instead of falling back to a header search, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's `find_*` searches out of the
## host's `/usr` (not the compiler's own default paths, nor pkg-config's;
## see the sdl3 recipe).
## The X11 headers are needed for `SDL_syswm.h` (Nixpkgs' X11 support). The
## test programs are not built (they probe OpenGL), and no static
## `libSDL2.a` is built (upstream's default).
##
## `sdl2.pc` is installed next to `sdl2-compat.pc`: SDL 2 programs and the
## SDL2 add-ons ask pkg-config for `sdl2`, and the freedesktop pkg-config
## does not resolve the `Provides: sdl2` line that `sdl2-compat.pc` carries.
## Nixpkgs installs the same file as a symlink.
##
## `libSDL2-2.0.so.0` loads `libSDL3.so.0` by soname. Its RUNPATH is the one
## the build engine writes for every catalog library (`readelf -d` on the
## 2026-12-13 build): the toolchain's glibc store path, `$ORIGIN`,
## `$ORIGIN/../lib` and `$ORIGIN/../lib64`, then the `.repro/output/install`
## library directory of each build dependency, sdl3's first. So in the build
## tree SDL3 is found through RUNPATH (the family check holds that library
## back to prove nothing else answers); in a composed system those
## build-tree entries do not exist and SDL3 is found in `/usr/lib` through
## `$ORIGIN/../lib` or the loader's default path. The recipe adds no RUNPATH
## of its own; Nixpkgs instead points RUNPATH at SDL3's store path.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sdl2-compat/package.nix` (2.32.74,
## with SDL3 built without tray support). Its `find-headers.patch` serves
## Nixpkgs' `SDL2_PATH` setup hook and does not apply here. Spack has no
## sdl2-compat package (its `sdl2` builds SDL 2 itself). Option mirrored:
## `x11` (Nixpkgs builds with X11 headers on Linux; upstream
## `SDL2COMPAT_X11`).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl2CompatVersion* = "2.32.74"
  Sdl2CompatSourceUrl* =
    "https://www.libsdl.org/release/sdl2-compat-" & Sdl2CompatVersion &
      ".tar.gz"
  Sdl2CompatSourceHash* =
    "ec68abde77e2e459c8abc4f9587b8976b5d2a657b2bfda2fb3a079b0f8924588"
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
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
    "grep",
  ]
  Sdl2CompatBuildDeps* = [
    "sdl3 >=3.4.0",
    "libx11",
    "xorgproto",
  ]

proc sdl2CompatFeatureOptions*(x11: bool): seq[string] =
  @["SDL2COMPAT_X11=" & (if x11: "ON" else: "OFF")]

package sdl2CompatSource:
  versions:
    "2.32.74":
      sourceRevision = "release-" & Sdl2CompatVersion
      sourceUrl = Sdl2CompatSourceUrl
      sourceRepository = Sdl2CompatSourceRepository

  fetch:
    url: Sdl2CompatSourceUrl
    sha256: Sdl2CompatSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.23"
    "ninja >=1.10"
    "gcc >=11"
    ## Adds the `sdl2.pc` install rule once.
    "grep"

  buildDeps:
    ## SDL3's headers (3.4 or later: `SDL_dlopennote.h`).
    "sdl3 >=3.4.0"
    ## X11 headers for `SDL_syswm.h`; FindX11 also wants libX11 itself.
    "libx11"
    "xorgproto"

  config:
    ## Nixpkgs builds with X11 on Linux (upstream `SDL2COMPAT_X11`).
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
    ## Loaded at run time; every SDL 2 call is forwarded to it.
    "sdl3 >=3.2.12"
