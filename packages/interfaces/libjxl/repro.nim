## libjxl -- the JPEG XL reference implementation: `libjxl`,
## `libjxl_threads` and `libjxl_cms`.
##
## The canonical identity that image viewers, gdk-pixbuf loaders,
## ImageMagick and browsers name for JPEG XL. Upstream's Linux x86_64
## release assets hold statically linked command-line tools only (no
## library, headers or pkg-config files), so no archive realization of
## this library identity is pinned here; the catalog builds it from
## `packages/source/libjxl`.

import repro_project_dsl

package libjxl:
  versions:
    "0.13.0":
      sourceRepository = "https://github.com/libjxl/libjxl"

  library libjxl:
    ## The encoder and decoder, `libjxl.pc`.
    kind shared

  library libjxl_threads:
    ## The thread-pool runner, `libjxl_threads.pc`.
    kind shared

  library libjxl_cms:
    ## The colour-management interface over lcms2, `libjxl_cms.pc`.
    kind shared
