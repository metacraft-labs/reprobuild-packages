## sdl3 -- Simple DirectMedia Layer 3, the cross-platform library for
## windows, input, audio, cameras and GPU rendering (libsdl-org/SDL).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/sdl3`, which builds
## `libSDL3.so.0`, its headers, `sdl3.pc` and the `SDL3` CMake package.
## Programs written for SDL 2 reach it through `sdl2-compat`. No archive
## arm: upstream's release binaries are for Windows and macOS only.

import repro_project_dsl

package sdl3:
  versions:
    "3.4.22":
      sourceRepository = "https://github.com/libsdl-org/SDL"

  library libSDL3:
    ## `libSDL3.so.0` with the `SDL3/` headers, `sdl3.pc` and the `SDL3`
    ## CMake package, plus the static test-helper archive `libSDL3_test.a`.
    kind shared
