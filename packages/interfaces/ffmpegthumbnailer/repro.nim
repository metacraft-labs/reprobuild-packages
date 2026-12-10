## ffmpegthumbnailer -- a lightweight video thumbnailer built on FFmpeg.
##
## `ffmpegthumbnailer -i <video> -o <image>` decodes one frame of a video
## (or the cover art of an audio file) and writes it as a scaled PNG or JPEG
## thumbnail. File managers call it through freedesktop `.thumbnailer`
## entries, and `libffmpegthumbnailer` offers the same to programs.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/ffmpegthumbnailer`.
##
## The release archive is upstream's Linux x86_64 build of 2.4.2
## (`ffmpegthumbnailer-linux-x86_64.tar.gz`, a release asset of tag
## `v2.4.2`). It holds one statically linked `ffmpegthumbnailer` executable
## at its root, so nothing is stripped, and no library or headers: it
## realizes the executable only. Upstream publishes no checksum for it; the
## SHA-256 below was computed over the archive downloaded from that URL on
## 2026-12-10.

import repro_project_dsl

const
  FfmpegthumbnailerVersion = "2.4.2"
  FfmpegthumbnailerReleaseBase =
    "https://github.com/dirkvdb/ffmpegthumbnailer/releases/download/v" &
      FfmpegthumbnailerVersion & "/"

package ffmpegthumbnailer:
  provisioning:
    tarball url = FfmpegthumbnailerReleaseBase &
        "ffmpegthumbnailer-linux-x86_64.tar.gz",
      sha256 = "6a973f67741022cdcf9d095586292b1a7593ed7f9e59fda99fde87a68e231f05",
      archiveType = "tar.gz",
      executablePath = "ffmpegthumbnailer",
      packageId = "ffmpegthumbnailer@" & FfmpegthumbnailerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ffmpegthumbnailer@" & FfmpegthumbnailerVersion &
        ":linux-x86_64:sha256:6a973f67741022cdcf9d095586292b1a7593ed7f9e59fda99fde87a68e231f05",
      version = FfmpegthumbnailerVersion

  executable ffmpegthumbnailer:
    ## `ffmpegthumbnailer -i <input> -o <output> [-s <size>]`.
    discard

  library libFfmpegthumbnailer:
    ## `libffmpegthumbnailer.so.5`, its `libffmpegthumbnailer/` headers and
    ## `libffmpegthumbnailer.pc`.
    discard
