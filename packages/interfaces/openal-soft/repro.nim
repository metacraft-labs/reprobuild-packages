## openal-soft -- OpenAL Soft, a software implementation of the OpenAL 3D
## audio API (kcat/openal-soft).
##
## Programs render positional sound, environmental effects and HRTF through
## the OpenAL API, and OpenAL Soft mixes it onto the system's sound backend.
## KDE Games' libkdegames plays its sound effects through it.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/openal-soft`. No archive arm:
## upstream publishes binaries for Windows only.

import repro_project_dsl

package `openal-soft`:
  versions:
    "1.25.2":
      sourceRepository = "https://github.com/kcat/openal-soft"

  library openal:
    ## `libopenal.so.1`, with the `AL/` headers, `openal.pc` and the
    ## `OpenAL` CMake package.
    kind shared
