## ffmpegthumbnailer built from its upstream tagged source.
##
## ffmpegthumbnailer decodes one frame of a video file with FFmpeg's
## libraries and writes it as a scaled PNG or JPEG thumbnail. The build
## installs the `ffmpegthumbnailer` executable, `libffmpegthumbnailer.so.5`
## with its headers and `libffmpegthumbnailer.pc`, the man page and the
## freedesktop `.thumbnailer` entries that file managers read.
##
## ## Source and digest
##
## Upstream publishes no source tarball for 2.4.x (its release assets are
## static executables) and no checksums, so the fetch pins GitHub's archive
## of tag `v2.4.2` (commit `f54fc078d4b90fd5a2299e8bfd9a18423002be94`), the
## file Homebrew, FreeBSD ports and MacPorts fetch. The SHA-256 below is
## that of the archive downloaded from that URL (1369353 bytes); Homebrew,
## FreeBSD ports and MacPorts record the same digest.
##
## ## Build shape
##
## CMake with Ninja. FFmpeg (`libavcodec`, `libavformat`, `libavutil`,
## `libavfilter`; 6.1 or newer) is found through pkg-config; libjpeg and
## libpng through CMake's `FindJPEG` and `FindPNG`, which also wants zlib.
## libswscale is not used: frames are scaled by libavfilter's `scale`
## filter.
##
## ## Options
##
## Nixpkgs exposes no options for this package; its CMake flags are
## reproduced: `ENABLE_THUMBNAILER` and `ENABLE_AUDIO_THUMBNAILER` on, which
## install the video and audio `.thumbnailer` entries. Its `postPatch` of
## `libffmpegthumbnailer.pc.in` is not needed: upstream fixed that file in
## 2.2.3. GIO support (opening GIO file URIs, with `libgio-2.0.so.0`
## loaded through `dlopen`) stays off, as upstream and Nixpkgs default it,
## so the executable never loads a library this recipe does not declare. The
## tests are off: they build Catch2 suites, and when configure finds an
## `ffmpeg` program on the host it adds encoding tests that depend on it.
## Spack has no package for ffmpegthumbnailer.
##
## ## Thumbnailer entries
##
## File managers run the `.thumbnailer` entries on files a user browses.
## Upstream's entries set no input protocol allowlist, which leaves the
## choice to FFmpeg's own defaults; as hardening, the recipe makes both
## entries pass `-P file`, ffmpegthumbnailer's allowlist option, so they
## read local files only, including the inputs a playlist names. The
## playlist media types (`video/vnd.mpegurl`, `audio/scpls`,
## `audio/x-ms-asx`, `audio/x-ms-wax`) are dropped from the entries'
## `MimeType` lists, because a playlist holds no picture to thumbnail.
## Each edit is checked, so the build fails if an upstream entry changes
## shape.
##
## Which codecs a thumbnail can be decoded from is set by the catalog's
## FFmpeg build (its default decoder set), not by this recipe.
##
## ## Verification
##
## Not built: the recipe's contract test checks its declarations only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FfmpegthumbnailerVersion* = "2.4.2"
  FfmpegthumbnailerSourceUrl* =
    "https://github.com/dirkvdb/ffmpegthumbnailer/archive/refs/tags/v" &
      FfmpegthumbnailerVersion & ".tar.gz"
  FfmpegthumbnailerSourceHash* =
    "56816a9e3f9fc2a86d37cbc970933f826937ddc4e48733748085ca72ffa776d6"
  FfmpegthumbnailerSourceRepository* =
    "https://github.com/dirkvdb/ffmpegthumbnailer"
  FfmpegthumbnailerCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "ENABLE_SHARED=ON",
    "ENABLE_STATIC=OFF",
    "ENABLE_TESTS=OFF",
    "ENABLE_GIO=OFF",
    "ENABLE_THUMBNAILER=ON",
    "ENABLE_AUDIO_THUMBNAILER=ON",
  ]
  FfmpegthumbnailerVideoEntry* = "src/dist/ffmpegthumbnailer.thumbnailer"
  FfmpegthumbnailerAudioEntry* =
    "src/dist/ffmpegthumbnailer-audio.thumbnailer"
  FfmpegthumbnailerEntryPatches* = [
    # Both entries read local files only.
    "sed -i 's|^Exec=ffmpegthumbnailer \\(-P file \\)*|" &
      "Exec=ffmpegthumbnailer -P file |' " &
      FfmpegthumbnailerVideoEntry & " " & FfmpegthumbnailerAudioEntry,
    # Playlists hold no picture to thumbnail.
    "sed -i 's|video/vnd\\.mpegurl;||' " & FfmpegthumbnailerVideoEntry,
    "sed -i -e 's|audio/scpls;||' -e 's|audio/x-ms-asx;||' " &
      "-e 's|audio/x-ms-wax;||' " & FfmpegthumbnailerAudioEntry,
    # Fail the build if an entry did not take the edits.
    "grep -q '^Exec=ffmpegthumbnailer -P file ' " &
      FfmpegthumbnailerVideoEntry,
    "grep -q '^Exec=ffmpegthumbnailer -P file ' " &
      FfmpegthumbnailerAudioEntry,
    "if grep -q -e mpegurl -e scpls -e x-ms-asx -e x-ms-wax " &
      FfmpegthumbnailerVideoEntry & " " & FfmpegthumbnailerAudioEntry &
      "; then exit 1; fi",
  ]
  FfmpegthumbnailerNativeBuildDeps* = [
    "cmake >=3.12",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  FfmpegthumbnailerBuildDeps* = [
    "ffmpeg >=6.1",
    "libjpeg",
    "libpng >=1.6",
    "zlib >=1.2",
  ]

package ffmpegthumbnailerSource:
  versions:
    "2.4.2":
      sourceRevision = "v" & FfmpegthumbnailerVersion
      sourceUrl = FfmpegthumbnailerSourceUrl
      sourceRepository = FfmpegthumbnailerSourceRepository

  fetch:
    url: FfmpegthumbnailerSourceUrl
    sha256: FfmpegthumbnailerSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `cmake_minimum_required(VERSION 3.12)`.
    "cmake >=3.12"
    "ninja >=1.10"
    ## The sources are C++17.
    "gcc >=11"
    ## `cmake/FindFFmpeg.cmake` calls `pkg_check_modules` for FFmpeg.
    "pkg-config"

  buildDeps:
    ## libavcodec, libavformat, libavutil and libavfilter; the sources use
    ## FFmpeg 6.1 interfaces without version guards.
    "ffmpeg >=6.1"
    ## JPEG and PNG output; each image writer is compiled only when CMake
    ## finds its library.
    "libjpeg"
    "libpng >=1.6"
    ## `FindPNG` links zlib.
    "zlib >=1.2"

  config:
    discard

  executable ffmpegthumbnailer:
    ## `ffmpegthumbnailer -i <input> -o <output> [-s <size>]`.
    discard

  library libFfmpegthumbnailer:
    ## `libffmpegthumbnailer.so.5`, its headers and `.pc` file.
    discard

  build:
    setCurrentOwningPackageOverride("ffmpegthumbnailerSource")
    try:
      let pkg = cmake_package(srcDir = "./src", generator = "Ninja",
        cacheVars = @FfmpegthumbnailerCacheVars,
        srcPatches = @FfmpegthumbnailerEntryPatches)
      discard pkg.executable("ffmpegthumbnailer")
      discard pkg.library("libFfmpegthumbnailer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ffmpeg >=6.1"
    "libjpeg"
    "libpng >=1.6"
    "zlib >=1.2"
