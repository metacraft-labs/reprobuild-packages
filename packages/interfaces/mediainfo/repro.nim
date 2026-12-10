## mediainfo -- MediaArea's command-line tool that reports the technical and
## tag metadata of audio and video files.
##
## `mediainfo <file>` prints the container, every stream's codec, duration,
## bit rate, frame rate, sample rate and channel layout, and the file's
## tags, as text or as JSON, XML or other structured output. It is the
## command-line front end of MediaInfoLib (`libmediainfo`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/mediainfo`.
##
## The release archive is MediaArea's Linux x86_64 build of the command-line
## tool for 26.10 (`MediaInfo_CLI_26.10_Lambda_x86_64.zip`). It holds
## `bin/mediainfo` and `LICENSE` at its root, so nothing is stripped. The
## executable links MediaInfoLib, ZenLib, libcurl and OpenSSL 1.1.1n
## statically, and needs glibc 2.25 or newer, libstdc++ and zlib
## (`libz.so.1`) from the host. MediaArea publishes no checksum for it; the
## SHA-256 below was computed over the archive downloaded from that URL on
## 2026-12-10.

import repro_project_dsl

package mediainfo:
  provisioning:
    tarball url = "https://mediaarea.net/download/binary/mediainfo/26.10/MediaInfo_CLI_26.10_Lambda_x86_64.zip",
      sha256 = "3087b8d4906a47d876a66a500b8a6af63de8e9da9992d295a702b4ca79fb3fdd",
      archiveType = "zip",
      executablePath = "bin/mediainfo",
      packageId = "mediainfo@26.10",
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mediainfo@26.10:linux-x86_64:sha256:3087b8d4906a47d876a66a500b8a6af63de8e9da9992d295a702b4ca79fb3fdd",
      version = "26.10"

  executable mediainfo:
    ## `mediainfo [options] <file>...`: report the metadata of media files.
    discard
