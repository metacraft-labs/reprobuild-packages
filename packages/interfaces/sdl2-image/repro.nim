## sdl2-image -- SDL2_image, image file loading for SDL2 programs
## (libsdl-org/SDL_image, 2.x series).
##
## Loads BMP, GIF, JPEG, LBM, PCX, PNG, PNM, QOI, SVG, TGA, XCF, XPM and XV
## images into SDL surfaces, and saves PNG and JPEG. The canonical identity
## of the package; the from-source realization is
## `packages/source/sdl2-image`, built against `sdl2-compat`, with PNG and
## JPEG through libpng and libjpeg and without TIFF, WebP, AVIF or JPEG XL. No archive arm:
## upstream publishes no Linux binaries.

import repro_project_dsl

package `sdl2-image`:
  versions:
    "2.8.12":
      sourceRepository = "https://github.com/libsdl-org/SDL_image"

  library libSDL2_image:
    ## `libSDL2_image-2.0.so.0`, `SDL2/SDL_image.h`, `SDL2_image.pc` and the
    ## `SDL2_image` CMake package.
    kind shared
