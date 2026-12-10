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
## file Homebrew, FreeBSD ports and MacPorts fetch. GitHub's archive
## endpoint refused the sandbox this recipe was written in, so the SHA-256
## below was computed over that archive regenerated from the tag with
## `git archive` (umask 0002, `gzip -n`): 1369353 bytes, the size FreeBSD
## ports and MacPorts record, and the SHA-256 that Homebrew, FreeBSD ports
## and MacPorts record. The same method reproduces the SHA-256 Arch records
## for the `v2.3.1` archive.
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
## tests are
## off: they build Catch2 suites, and when configure finds an `ffmpeg`
## program on the host it adds encoding tests that depend on it. Spack has
## no package for ffmpegthumbnailer.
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
        cacheVars = @FfmpegthumbnailerCacheVars)
      discard pkg.executable("ffmpegthumbnailer")
      discard pkg.library("libFfmpegthumbnailer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ffmpeg >=6.1"
    "libjpeg"
    "libpng >=1.6"
    "zlib >=1.2"
