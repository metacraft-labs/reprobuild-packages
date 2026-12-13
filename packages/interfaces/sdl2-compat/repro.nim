## sdl2-compat -- the SDL2 API implemented on top of SDL3
## (libsdl-org/sdl2-compat).
##
## The catalog's SDL2: programs written for SDL 2.x (Neverball, OpenTTD,
## AntiMicroX, ...) build against its `SDL2/` headers and link
## `libSDL2-2.0.so.0`, which loads SDL3 at run time and forwards every call
## to it. It is the canonical identity those programs name, so profiles,
## data files and provisioning contributions agree on it. The from-source
## realization is `packages/source/sdl2-compat`. No archive arm: upstream
## publishes no Linux binaries.

import repro_project_dsl

package `sdl2-compat`:
  versions:
    "2.32.74":
      sourceRepository = "https://github.com/libsdl-org/sdl2-compat"

  library libSDL2:
    ## `libSDL2-2.0.so.0`, the static `libSDL2main.a` and `libSDL2_test.a`,
    ## the `SDL2/` headers, `sdl2.pc` (also as `sdl2-compat.pc`),
    ## `sdl2-config` and the `SDL2` CMake package.
    kind both
