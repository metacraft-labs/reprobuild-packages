## brotli -- Google's Brotli compression: `libbrotlicommon`,
## `libbrotlidec`, `libbrotlienc` and the `brotli` command-line tool.
##
## The canonical identity that HTTP clients and font libraries (curl,
## freetype, libsoup3, woff2, libjxl) name for Brotli support. Upstream's
## releases carry source and Windows binaries only, no Linux x86_64 build,
## so no archive realization is pinned here; the catalog builds it from
## `packages/source/brotli`.

import repro_project_dsl

package brotli:
  versions:
    "1.2.1":
      sourceRepository = "https://github.com/google/brotli"

  library libbrotlicommon:
    ## Shared dictionary and helpers, `libbrotlicommon.pc`.
    kind shared

  library libbrotlidec:
    ## The decoder, `libbrotlidec.pc`.
    kind shared

  library libbrotlienc:
    ## The encoder, `libbrotlienc.pc`.
    kind shared

  executable brotli:
    ## The command-line compressor (`brotli --version`).
    discard
