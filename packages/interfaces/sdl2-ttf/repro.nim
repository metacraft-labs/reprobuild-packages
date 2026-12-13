## sdl2-ttf -- SDL2_ttf, TrueType and OpenType text rendering for SDL2
## programs (libsdl-org/SDL_ttf, 2.x series).
##
## Renders UTF-8 text to SDL surfaces through FreeType, with HarfBuzz for
## complex-script shaping. Neverball draws its menus and HUD with it. The
## canonical identity of the package; the from-source realization is
## `packages/source/sdl2-ttf`, built against `sdl2-compat`. No archive arm:
## upstream publishes no Linux binaries.

import repro_project_dsl

package `sdl2-ttf`:
  versions:
    "2.24.0":
      sourceRepository = "https://github.com/libsdl-org/SDL_ttf"

  library libSDL2_ttf:
    ## `libSDL2_ttf-2.0.so.0`, `SDL2/SDL_ttf.h`, `SDL2_ttf.pc` and the
    ## `SDL2_ttf` CMake package.
    kind shared
