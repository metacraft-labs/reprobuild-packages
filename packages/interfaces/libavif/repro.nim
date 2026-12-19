## libavif -- the AV1 Image File Format library, `libavif`.
##
## The canonical identity that gdk-pixbuf loaders, image viewers,
## ImageMagick and browsers name for AVIF. Upstream's Linux release asset
## (`linux-artifacts.zip`) holds statically linked command-line tools only
## (no library, headers or pkg-config file), so no archive realization of
## this library identity is pinned here; the catalog builds it from
## `packages/source/libavif`.

import repro_project_dsl

package libavif:
  versions:
    "1.4.2":
      sourceRepository = "https://github.com/AOMediaCodec/libavif"

  library libavif:
    ## `libavif.so.16`, `libavif.pc` and the CMake package `libavif`.
    kind shared
