## libzen (ZenLib) built from MediaArea's source release.
##
## ZenLib is the C++ utility library MediaInfoLib (`libmediainfo`) and the
## MediaInfo tools are written against: strings, files, threads, numbers. It
## has no dependency beyond the C++ runtime and pthreads.
##
## ## Source and digest
##
## MediaArea's own source release, `libzen_0.4.41.tar.bz2` from
## mediaarea.net. MediaArea publishes no checksum for its source tarballs, so
## the SHA-256 below was computed over bytes downloaded from that URL on
## 2026-12-10. It equals the hash Nixpkgs records for the same file.
##
## ## Build shape
##
## The autotools project is `Project/GNU/Library`. The tarball ships its
## `configure.ac` and `Makefile.am` but no generated `configure`, so the
## build regenerates it with `autoreconf -fi`, as upstream's `autogen.sh`
## and Nixpkgs' `autoreconfHook` do. It is built in that directory, as
## Nixpkgs does: `Makefile.am` names its sources as `../../../Source/...`
## with `subdir-objects` and adds `-I../../../Source` relative to the build
## directory, so a separate build directory would neither find the headers
## nor keep its objects inside the build tree.
##
## The configure options are Nixpkgs': a shared library only. The install
## puts `libzen.so.0`, the `ZenLib/` headers and `libzen.pc` under the
## prefix. Spack has no package for ZenLib, and Nixpkgs exposes no build
## option for it, so the recipe offers none.
##
## ## Verification
##
## Not built: the recipe's contract test checks its declarations only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibzenVersion* = "0.4.41"
  LibzenSourceUrl* =
    "https://mediaarea.net/download/source/libzen/" & LibzenVersion &
      "/libzen_" & LibzenVersion & ".tar.bz2"
  LibzenSourceHash* =
    "eb237d7d3dca6dc6ba068719420a27de0934a783ccaeb2867562b35af3901e2d"
  LibzenSourceRepository* = "https://github.com/MediaArea/ZenLib"
  LibzenProjectDir* = "src/Project/GNU/Library"
    ## Upstream's autotools project inside the extracted tree; also the
    ## build directory.
  LibzenConfigureOptions* = [
    "--enable-shared",
    "--disable-static",
  ]
  LibzenNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "autoconf",
    "automake",
    "libtool",
    "m4",
    "make",
    "gcc >=11",
  ]

package libzenSource:
  versions:
    "0.4.41":
      sourceRevision = "v" & LibzenVersion
      sourceUrl = LibzenSourceUrl
      sourceRepository = LibzenSourceRepository

  fetch:
    url: LibzenSourceUrl
    sha256: LibzenSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## configure and config.status invoke these tools.
    "awk"
    "cmp"
    "diff"
    ## `autoreconf -fi` regenerates `configure`, `Makefile.in` and the
    ## libtool scripts the tarball does not ship.
    "autoconf"
    "automake"
    "libtool"
    "m4"
    "make"
    ## ZenLib is C++11.
    "gcc >=11"

  config:
    discard

  library libZen:
    ## `libzen.so.0`, the `ZenLib/` headers and `libzen.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libzenSource")
    try:
      let pkg = autotools_package(
        srcDir = "./" & LibzenProjectDir,
        buildDir = LibzenProjectDir,
        configureOptions = @LibzenConfigureOptions,
        patchHardcodedFile = true)
      discard pkg.library("libZen")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
