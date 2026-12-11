## libavif built from the upstream tag, decoding through dav1d.
##
## C11, CMake. This build decodes AVIF with the catalog's dav1d and has no
## AV1 encoder: the libaom encoder belongs with the video codecs and is not
## in the catalog yet.
##
## Source: upstream publishes no source tarball and no checksums (its
## release assets are tool binaries), so the fetch pins the GitHub tag
## archive. Its SHA-256 was computed over Debian's
## `libavif_1.4.2.orig.tar.gz`, downloaded from deb.debian.org, which is
## byte-identical to the tag archive: a local `git archive` of v1.4.2 piped
## through `gzip -n` reproduces the same bytes, and Debian's `.dsc` records
## the same digest.
##
## Build status: built in the cloud sandbox (V2).
##
## Flags follow Nixpkgs' `libavif` for the decoder (`AVIF_CODEC_DAV1D=
## SYSTEM`; libavif 1.2 and later ignore the old `ON` spelling and build
## without a decoder) and differ where the catalog lacks a dependency:
## no aom encoder, and `AVIF_LIBYUV=OFF`, which compiles libavif's bundled
## subset of libyuv instead of failing on a missing system libyuv. The
## apps (avifenc, avifdec) are off because they need the libargparse
## sources as a second download; the gdk-pixbuf loader, which Nixpkgs
## builds, is off too. `FETCHCONTENT_FULLY_DISCONNECTED` makes any option
## that would download fail instead. Spack has no variants for this package
## and builds it without any codec, so nothing is mirrored from it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibavifVersion* = "1.4.2"
  LibavifSourceUrl* =
    "https://github.com/AOMediaCodec/libavif/archive/refs/tags/v" &
      LibavifVersion & ".tar.gz"
  LibavifSourceHash* =
    "2b645287340ba5a631d268b551dc2d72bd73ac33335962dd36dcdb6d8366921d"
  LibavifSourceRepository* = "https://github.com/AOMediaCodec/libavif"
  LibavifBuildDir* = ".repro/build/libavif"
  LibavifCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_SHARED_LIBS=ON",
    "AVIF_CODEC_DAV1D=SYSTEM",
    "AVIF_CODEC_AOM=OFF",
    "AVIF_CODEC_RAV1E=OFF",
    "AVIF_CODEC_SVT=OFF",
    "AVIF_CODEC_LIBGAV1=OFF",
    "AVIF_CODEC_AVM=OFF",
    "AVIF_LIBYUV=OFF",
    "AVIF_LIBSHARPYUV=OFF",
    "AVIF_LIBXML2=OFF",
    "AVIF_BUILD_APPS=OFF",
    "AVIF_BUILD_TESTS=OFF",
    "AVIF_GTEST=OFF",
    "AVIF_BUILD_EXAMPLES=OFF",
    "AVIF_BUILD_GDK_PIXBUF=OFF",
    "AVIF_BUILD_MAN_PAGES=OFF",
    "AVIF_ENABLE_WERROR=OFF",
    "FETCHCONTENT_FULLY_DISCONNECTED=ON",
  ]
  LibavifNativeBuildDeps* = [
    "cmake >=3.22",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  LibavifBuildDeps* = [
    "dav1d >=1.0",
  ]

package libavifSource:
  versions:
    "1.4.2":
      sourceRevision = "v" & LibavifVersion
      sourceUrl = LibavifSourceUrl
      sourceRepository = LibavifSourceRepository

  fetch:
    url: LibavifSourceUrl
    sha256: LibavifSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.22"
    "ninja >=1.10"
    "gcc >=11"
    ## dav1d is found through pkg-config (`Finddav1d.cmake`).
    "pkg-config"

  buildDeps:
    ## The AV1 decoder (`AVIF_CODEC_DAV1D=SYSTEM`).
    "dav1d >=1.0"

  config:
    discard

  library libavif:
    discard

  build:
    setCurrentOwningPackageOverride("libavifSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = LibavifBuildDir,
        generator = "Ninja",
        cacheVars = @LibavifCacheVars)
      discard pkg.library("libavif")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "dav1d >=1.0"
