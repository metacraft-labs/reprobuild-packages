## sdl2-net -- SDL2_net, a small portable TCP and UDP networking library
## for SDL2 programs (libsdl-org/SDL_net, 2.x series).
##
## The canonical identity of the package; the from-source realization is
## `packages/source/sdl2-net`, built against `sdl2-compat`. No archive arm:
## upstream publishes no Linux binaries.

import repro_project_dsl

package `sdl2-net`:
  versions:
    "2.4.0":
      sourceRepository = "https://github.com/libsdl-org/SDL_net"

  library libSDL2_net:
    ## `libSDL2_net-2.0.so.0`, `SDL2/SDL_net.h`, `SDL2_net.pc` and the
    ## `SDL2_net` CMake package.
    kind shared
