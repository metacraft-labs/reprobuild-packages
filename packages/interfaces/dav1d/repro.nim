## dav1d -- VideoLAN's AV1 video decoder: `libdav1d` and the `dav1d`
## command-line decoder.
##
## The canonical identity that AV1 consumers (ffmpeg, mpv, libavif,
## libheif, browsers) name. Upstream publishes source releases only, no
## Linux x86_64 binaries, so no archive realization is pinned here; the
## catalog builds it from `packages/source/dav1d`.

import repro_project_dsl

package dav1d:
  versions:
    "1.5.5":
      sourceRepository = "https://code.videolan.org/videolan/dav1d"

  library libdav1d:
    ## `libdav1d.so.7`, described by `dav1d.pc`.
    kind shared

  executable dav1d:
    ## The command-line AV1 decoder (`dav1d --version`).
    discard
