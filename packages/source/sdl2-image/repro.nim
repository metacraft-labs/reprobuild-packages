## SDL2_image built from its upstream release.
##
## SDL2_image loads images (PNG, JPEG, GIF, BMP, TGA, QOI, SVG, XPM, ...)
## into SDL 2 surfaces. Here it builds against `sdl2-compat`.
##
## Source: the release archive `SDL2_image-2.8.12.tar.gz` from libsdl.org
## (the GitHub release asset is byte-identical). Upstream publishes no
## checksum file; the archive carries detached OpenPGP signatures by Sam
## Lantinga, and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377
## A776 3BE6 and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B).
## The SHA-256 below is that of the verified archive.
##
## License: zlib (the bundled stb_image and nanosvg are public domain or
## MIT, zlib-compatible).
## Verification: the contract tests check the fetch, the dependencies and the
## configure options. The SDL2 family check in
## `packages/source/sdl2-compat/tests` decodes a PNG through a built copy.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## library, shared only, without samples or tests. PNG and JPEG are decoded
## by the bundled stb_image (`SDL2IMAGE_BACKEND_STB`, Nixpkgs' default);
## BMP, GIF, LBM, PCX, PNM, QOI, SVG, TGA, XCF, XPM and XV need no library.
## `SDL2IMAGE_STRICT` makes any format whose library is missing fail
## configure, `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` does the same for SDL2, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's probes out of the host's `/usr`.
##
## Formats off where Nixpkgs has them on: TIFF (the catalog's libtiff builds
## against a source-built glibc, which nothing else here needs) and WebP
## (the catalog has no libwebp). AVIF and JPEG XL are off as in Nixpkgs.
## Open for the catalog's owners.
##
## Patches: upstream's fix for an out-of-bounds read in the LBM loader,
## which came after 2.8.12: the net change of SDL2-branch commits d160d46
## ("Fixed potential out of bounds read in the LBM loader") and b935816
## ("fix build."), as one patch so that a rerun of the patch step can tell
## it is already applied. Nixpkgs applies the same fix from the main branch
## (5cfbe85); d160d46 is its SDL2-branch backport.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/SDL2_image/package.nix` (2.8.12,
## autotools, with `enableSTB` defaulting to true) and Spack
## `repos/spack_repo/builtin/packages/sdl2_image/package.py` (SDL2 only).
## Nixpkgs' `enableSTB` is not mirrored: turning it off needs libpng and
## libjpeg, which this recipe does not declare.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl2ImageVersion* = "2.8.12"
  Sdl2ImageSourceUrl* =
    "https://www.libsdl.org/projects/SDL_image/release/SDL2_image-" &
      Sdl2ImageVersion & ".tar.gz"
  Sdl2ImageSourceHash* =
    "393f5efb50536ec13ca4f4affb69cc9966d3c3f969e6c5e701faddf9f9785381"
  Sdl2ImageSourceRepository* = "https://github.com/libsdl-org/SDL_image"
  Sdl2ImageCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON",
    "BUILD_SHARED_LIBS=ON",
    "SDL2IMAGE_INSTALL=ON",
    "SDL2IMAGE_STRICT=ON",
    "SDL2IMAGE_VENDORED=OFF",
    "SDL2IMAGE_DEPS_SHARED=OFF",
    "SDL2IMAGE_BACKEND_STB=ON",
    "SDL2IMAGE_TIF=OFF",
    "SDL2IMAGE_WEBP=OFF",
    "SDL2IMAGE_AVIF=OFF",
    "SDL2IMAGE_JXL=OFF",
    "SDL2IMAGE_SAMPLES=OFF",
    "SDL2IMAGE_TESTS=OFF",
  ]
  Sdl2ImagePatches* = [
    "patches/lbm-out-of-bounds-read.patch",
  ]
  Sdl2ImageNativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
    "patch",
  ]

proc applyPatchCommand*(patchFile: string): string =
  ## Applies `patchFile` to the extracted source once: a rerun of the
  ## patch step finds it already applied and leaves the tree alone.
  "if patch -d src -p1 -R -s -f --dry-run < ./" & patchFile &
    " >/dev/null 2>&1; then :; else patch -d src -p1 -s -f < ./" &
    patchFile & "; fi"

proc sdl2ImageSrcPatches*(): seq[string] =
  for patchFile in Sdl2ImagePatches:
    result.add(applyPatchCommand(patchFile))

package sdl2ImageSource:
  versions:
    "2.8.12":
      sourceRevision = "release-" & Sdl2ImageVersion
      sourceUrl = Sdl2ImageSourceUrl
      sourceRepository = Sdl2ImageSourceRepository

  fetch:
    url: Sdl2ImageSourceUrl
    sha256: Sdl2ImageSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.23"
    "ninja >=1.10"
    "gcc >=11"
    ## Applies upstream's LBM loader fix.
    "patch"

  buildDeps:
    "sdl2-compat >=2.30"

  config:
    discard

  library sdl2Image:
    ## `libSDL2_image-2.0.so.0`, with `SDL2/SDL_image.h`, `SDL2_image.pc`
    ## and the `SDL2_image` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("sdl2ImageSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @Sdl2ImageCmakeOptions,
        allowSourceWrites = true,
        srcPatches = sdl2ImageSrcPatches())
      discard pkg.library("sdl2Image")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sdl2-compat >=2.30"
