## ffmpegthumbnailer -- a lightweight video thumbnailer built on FFmpeg.
##
## `ffmpegthumbnailer -i <video> -o <image>` decodes one frame of a video
## (or the cover art of an audio file) and writes it as a scaled PNG or JPEG
## thumbnail. File managers call it through freedesktop `.thumbnailer`
## entries, and `libffmpegthumbnailer` offers the same to programs.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/ffmpegthumbnailer`, which builds against
## the catalog's FFmpeg and restricts the installed `.thumbnailer` entries to
## local files. Upstream's Linux release asset is a statically linked
## executable with its own copy of FFmpeg, so no release-archive realization
## is pinned.

import repro_project_dsl

package ffmpegthumbnailer:
  executable ffmpegthumbnailer:
    ## `ffmpegthumbnailer -i <input> -o <output> [-s <size>]`.
    discard

  library libFfmpegthumbnailer:
    ## `libffmpegthumbnailer.so.5`, its `libffmpegthumbnailer/` headers and
    ## `libffmpegthumbnailer.pc`.
    discard
