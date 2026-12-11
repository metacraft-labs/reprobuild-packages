## highway -- Google Highway, the portable C++ SIMD library with run-time
## CPU dispatch: `libhwy` and `libhwy_contrib`.
##
## The canonical identity that libjxl and other image codecs name (Nixpkgs
## calls it `libhwy`). Upstream publishes source releases only, no Linux
## x86_64 binaries, so no archive realization is pinned here; the catalog
## builds it from `packages/source/highway`.

import repro_project_dsl

package highway:
  versions:
    "1.4.0":
      sourceRepository = "https://github.com/google/highway"

  library libhwy:
    ## The core library, `libhwy.pc` and the CMake package `hwy`.
    kind shared

  library libhwy_contrib:
    ## Sorting, dot products, image and math helpers, `libhwy-contrib.pc`.
    kind shared
