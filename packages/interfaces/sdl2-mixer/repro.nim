## sdl2-mixer -- SDL2_mixer, multi-channel audio mixing and music playback
## for SDL2 programs (libsdl-org/SDL_mixer, 2.x series).
##
## Mixes sound effects on many channels and plays one music stream (WAV,
## Ogg Vorbis, FLAC, MP3 and others) through SDL's audio device. The
## canonical identity of the package; the from-source realization is
## `packages/source/sdl2-mixer`, built against `sdl2-compat` without FLAC
## or MP3. No archive arm: upstream publishes no Linux binaries.

import repro_project_dsl

package `sdl2-mixer`:
  versions:
    "2.8.2":
      sourceRepository = "https://github.com/libsdl-org/SDL_mixer"

  library libSDL2_mixer:
    ## `libSDL2_mixer-2.0.so.0`, `SDL2/SDL_mixer.h`, `SDL2_mixer.pc` and the
    ## `SDL2_mixer` CMake package.
    kind shared
