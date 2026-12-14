## SDL2_image built from its upstream release.
##
## SDL2_image loads images (PNG, JPEG, BMP, TGA, QOI, SVG, XPM, ...)
## into SDL 2 surfaces. Here it builds against `sdl2-compat`.
##
## Source: the release archive `SDL2_image-2.8.12.tar.gz` from libsdl.org
## (the GitHub release asset is byte-identical). Upstream publishes no
## checksum file; the archive carries detached OpenPGP signatures by Sam
## Lantinga, and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377
## A776 3BE6 and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B).
## The SHA-256 below is that of the verified archive.
##
## License: zlib (the bundled nanosvg is zlib-licensed; stb_image is in the
## archive but not built).
## Verification: the contract tests check the fetch, the dependencies, the
## configure options and that the source edits are wired into the build.
## `packages/source/sdl2-compat/tests/verify_sdl2_family.py` decodes a PNG
## and a JPEG through a built copy and checks that LBM images with an
## invalid bitplane count and an XPM image with a truncated colour line are
## rejected.
##
## Built: `repro build packages/source/sdl2-image` with Nix-provisioned tools
## (`--tool-provisioning=nix`) and every catalog dependency from its own
## source build (`--tool-provisioning-for <dep>=from-source`), on x86_64
## Linux, 2026-12-14, exit 0. SDL2_image 2.8.12 against sdl2-compat and the
## catalog's libpng, libjpeg and zlib, with the LBM and XPM source edits
## applied and GIF and XCF off.
## Output under `.repro/output/install/usr`:
## `lib/libSDL2_image-2.0.so.0.800.12` (SONAME `libSDL2_image-2.0.so.0`),
## `SDL2_image.pc`, `include/SDL2/SDL_image.h`.
## DT_NEEDED: libSDL2-2.0, libjpeg, libpng16, libz.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## library, shared only, without samples or tests. PNG and JPEG are decoded
## by the catalog's libpng (with zlib) and libjpeg, linked rather than
## loaded at run time (`SDL2IMAGE_BACKEND_STB=OFF`,
## `SDL2IMAGE_DEPS_SHARED=OFF`); the stb_image copy on the SDL2 branch lacks
## hardening that upstream added to it later on `main`. BMP, LBM, PCX,
## PNM, QOI, SVG, TGA, XPM and XV need no library. `SDL2IMAGE_STRICT`
## makes any format whose library is missing fail configure,
## `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` does the same for SDL2, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's `find_*` searches out of the
## host's `/usr` (not the compiler's own default paths; see the sdl3
## recipe).
##
## Formats off where Nixpkgs has them on: TIFF (the catalog's libtiff builds
## against a source-built glibc, which nothing else here needs) and WebP
## (the catalog has no libwebp). AVIF and JPEG XL are off as in Nixpkgs.
## XCF (GIMP's working format) is off: its loader in 2.8.12 lacks bounds
## checks that upstream `main` added later (760c986, f0b315c, 48c54f3),
## and no catalog consumer loads XCF files. GIF is off for the same kind of
## reason: the 2.8.12 LZW decoder can overrun its state stack on a
## malformed file (fixed upstream in b0c94a0), and no catalog consumer
## needs GIF; turning it off removes that decoder instead of carrying a
## patch whose test would need a crafted overrunning file in this public
## repository. Open for the catalog's owners.
##
## Source edits (upstream fixes after 2.8.12, each an in-place `sed` edit
## that is skipped when already applied and fails the build when the line
## it replaces is missing):
##
## * LBM: accept HAM images only with 6 or 8 bitplanes, and other planar
##   images only with at most 8 or exactly 24, as upstream `main` 7c5ff89
##   ("Improve LBM HAM image validation"). It supersedes the SDL2-branch
##   fix d160d46 (5cfbe85 on `main`), whose check it tightens.
## * LBM: ignore colour maps on 24-plane LBMs, as SDL3_image does: the
##   palette step runs only for surfaces that have a palette.
## * XPM: reject a colour line that ends before its colour specification,
##   as upstream `main` 0e13757 ("Fixed out of bounds read of invalid XPM
##   file").
##
## Prior art: Nixpkgs `pkgs/by-name/sd/SDL2_image/package.nix` (2.8.12,
## autotools, with `enableSTB` defaulting to true) and Spack
## `repos/spack_repo/builtin/packages/sdl2_image/package.py` (SDL2 only,
## with libpng and libjpeg). Nixpkgs' `enableSTB` is not mirrored: this
## recipe always uses libpng and libjpeg.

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
    "SDL2IMAGE_BACKEND_STB=OFF",
    "SDL2IMAGE_PNG=ON",
    "SDL2IMAGE_JPG=ON",
    "SDL2IMAGE_TIF=OFF",
    "SDL2IMAGE_XCF=OFF",
    "SDL2IMAGE_GIF=OFF",
    "SDL2IMAGE_WEBP=OFF",
    "SDL2IMAGE_AVIF=OFF",
    "SDL2IMAGE_JXL=OFF",
    "SDL2IMAGE_SAMPLES=OFF",
    "SDL2IMAGE_TESTS=OFF",
  ]
  Sdl2ImageNativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
    "grep",
    "sed",
  ]
  Sdl2ImageBuildDeps* = [
    "sdl2-compat >=2.30",
    "libpng >=1.6",
    "libjpeg",
    "zlib >=1.2.11",
  ]
  Sdl2ImageLbmFile* = "src/src/IMG_lbm.c"
  ## The 2.8.12 line and the condition of upstream 7c5ff89: HAM only with 6
  ## or 8 planes; other planar images with at most 8, or exactly 24.
  Sdl2ImageLbmOld* =
    "if ( !pbm && nbplanes > 8 && nbplanes != 24 && flagHAM == 0 ) {"
  Sdl2ImageLbmNew* =
    "if ( !pbm && (flagHAM ? (nbplanes != 6 && nbplanes != 8) : " &
      "(nbplanes > 8 && nbplanes != 24)) ) {"
  ## The 2.8.12 palette step, and the edit that runs it only for surfaces
  ## with a palette (so a 24-plane image's colour map is ignored).
  Sdl2ImageLbmPaletteOld* = "    if ( nbcolors>0 && flagHAM==0 )"
  Sdl2ImageLbmPaletteNew* =
    "    if ( nbcolors>0 && flagHAM==0 && Image->format->palette != NULL )"
  Sdl2ImageXpmFile* = "src/src/IMG_xpm.c"
  ## The 2.8.12 line that 0e13757 guards, and the check it adds after it.
  Sdl2ImageXpmAnchor* = "        p = line + cpp + 1;"
  Sdl2ImageXpmCheck* = [
    "        if (p >= (line + SDL_strlen(line))) {",
    "            error = \"Invalid color specification\";",
    "            goto done;",
    "        }",
  ]

proc sedEscape(text: string; replacement: bool): string =
  ## Escapes `text` for a `s/.../.../` expression in single quotes.
  doAssert '\'' notin text and '\n' notin text
  for c in text:
    if c in {'\\', '/'} or (replacement and c == '&') or
        (not replacement and c in {'.', '*', '[', ']', '^', '$'}):
      result.add('\\')
    result.add(c)

proc replaceLineCommand*(file, oldLine, newLine: string): string =
  ## Replaces `oldLine` with `newLine` in `file` once: a rerun finds
  ## `newLine` and leaves the file alone, and the step fails when neither
  ## line is there.
  "grep -qF '" & newLine & "' " & file & " || { sed -i 's/" &
    sedEscape(oldLine, false) & "/" & sedEscape(newLine, true) & "/' " &
    file & " && grep -qF '" & newLine & "' " & file & "; }"

proc insertAfterLineCommand*(file, anchorLine: string;
                             newLines: openArray[string]): string =
  ## Inserts `newLines` after the line that is exactly `anchorLine`, once:
  ## a rerun finds the first new line and leaves the file alone, and the
  ## step fails when the anchor is missing.
  var inserted = ""
  for line in newLines:
    inserted.add("\\n" & sedEscape(line, true))
  "grep -qF '" & newLines[0] & "' " & file & " || { sed -i 's/^" &
    sedEscape(anchorLine, false) & "$/&" & inserted & "/' " & file &
    " && grep -qF '" & newLines[0] & "' " & file & "; }"

proc sdl2ImageSrcPatches*(): seq[string] =
  @[replaceLineCommand(Sdl2ImageLbmFile, Sdl2ImageLbmOld, Sdl2ImageLbmNew),
    replaceLineCommand(Sdl2ImageLbmFile, Sdl2ImageLbmPaletteOld,
      Sdl2ImageLbmPaletteNew),
    insertAfterLineCommand(Sdl2ImageXpmFile, Sdl2ImageXpmAnchor,
      Sdl2ImageXpmCheck)]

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
    ## Apply the LBM and XPM source edits.
    "grep"
    "sed"

  buildDeps:
    "sdl2-compat >=2.30"
    ## PNG and JPEG decoding (and PNG saving).
    "libpng >=1.6"
    "libjpeg"
    "zlib >=1.2.11"

  config:
    discard

  library libSDL2_image:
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
      discard pkg.library("libSDL2_image")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sdl2-compat >=2.30"
    "libpng >=1.6"
    "libjpeg"
    "zlib >=1.2.11"
