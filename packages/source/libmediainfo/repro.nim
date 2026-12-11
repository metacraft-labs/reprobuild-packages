## libmediainfo (MediaInfoLib) built from MediaArea's source release.
##
## MediaInfoLib reads the technical and tag metadata of audio and video
## files: containers, codecs, streams, durations, bit rates, tags. It is the
## library behind the `mediainfo` command-line tool. It links ZenLib
## (`libzen`) and zlib; its hashing, AES, XML and formatting helpers are
## compiled in from the copies upstream ships under `Source/ThirdParty`.
##
## ## Source and digest
##
## MediaArea's own source release, `libmediainfo_26.10.tar.xz` from
## mediaarea.net. MediaArea publishes no checksum for its source tarballs, so
## the SHA-256 below was computed over bytes downloaded from that URL on
## 2026-12-10. It equals the hash Nixpkgs records for the same file.
##
## ## Build shape
##
## As for ZenLib: the autotools project is `Project/GNU/Library`, the
## tarball ships no generated `configure` (the build runs `autoreconf -fi`),
## and the build runs in that directory, because `Makefile.am` names its
## sources and include directories relative to it. `make install` installs
## `libmediainfo.so.0`, the `MediaInfo/` and `MediaInfoDLL/` headers and
## `libmediainfo.pc`, whose `Requires: libzen` hands consumers ZenLib's
## flags. configure finds ZenLib through `pkg-config libzen`. Upstream's
## `configure.ac` would first ask a `libzen-config` script found on the
## PATH, which the catalog's ZenLib does not install; the recipe removes
## that probe, so a `libzen-config` on the host is never consulted.
##
## ## Options
##
## The configure options are Nixpkgs' (`--enable-shared`) with the static
## library off. Nixpkgs builds with `curlSupport` on by default, which links
## libcurl so the library can read `http(s)://` and `ftp://` URLs. This
## recipe builds without it: `--without-libcurl` is explicit, and libmms
## and Graphviz are off as well, so configure never probes the host for any
## of them. A curl option is not offered, because dependency blocks are
## fixed when the recipe is compiled: the option could not add libcurl to
## the build closure, and enabling it would link whatever libcurl the host
## has. Local files are what a desktop inspects. Spack has no package for
## MediaInfoLib.
##
## ## Verification
##
## Not built: the recipe's contract test checks its declarations only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibmediainfoVersion* = "26.10"
  LibmediainfoSourceUrl* =
    "https://mediaarea.net/download/source/libmediainfo/" &
      LibmediainfoVersion & "/libmediainfo_" & LibmediainfoVersion & ".tar.xz"
  LibmediainfoSourceHash* =
    "a806fd36592549a03e810486f415a6858d4d8f14066bfbe97b32a447cd5eb590"
  LibmediainfoSourceRepository* = "https://github.com/MediaArea/MediaInfoLib"
  LibmediainfoProjectDir* = "src/Project/GNU/Library"
    ## Upstream's autotools project inside the extracted tree; also the
    ## build directory.
  LibmediainfoConfigureOptions* = [
    "--enable-shared",
    "--disable-static",
    "--without-libcurl",
    "--without-libmms",
    "--without-graphviz",
  ]
  LibmediainfoConfigureAc* = LibmediainfoProjectDir & "/configure.ac"
  LibmediainfoSourcePatches* = [
    # Find ZenLib through pkg-config only, never a host `libzen-config`.
    "sed -i 's/command -v libzen-config/:/' " & LibmediainfoConfigureAc,
    "if grep -q 'command -v lib' " & LibmediainfoConfigureAc &
      "; then exit 1; fi",
  ]
  LibmediainfoNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "autoconf",
    "automake",
    "libtool",
    "m4",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  LibmediainfoBuildDeps* = [
    "libzen >=0.4.41",
    "zlib >=1.2",
  ]

package libmediainfoSource:
  versions:
    "26.10":
      sourceRevision = "v" & LibmediainfoVersion
      sourceUrl = LibmediainfoSourceUrl
      sourceRepository = LibmediainfoSourceRepository

  fetch:
    url: LibmediainfoSourceUrl
    sha256: LibmediainfoSourceHash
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
    ## MediaInfoLib is C++11, with a few C third-party sources.
    "gcc >=11"
    ## configure finds ZenLib through `pkg-config libzen`, and
    ## `configure.ac` uses pkg.m4's `PKG_CHECK_MODULES`.
    "pkg-config"

  buildDeps:
    "libzen >=0.4.41"
    "zlib >=1.2"

  config:
    discard

  library libMediainfo:
    ## `libmediainfo.so.0`, its headers and `libmediainfo.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libmediainfoSource")
    try:
      let pkg = autotools_package(
        srcDir = "./" & LibmediainfoProjectDir,
        buildDir = LibmediainfoProjectDir,
        configureOptions = @LibmediainfoConfigureOptions,
        patchHardcodedFile = true,
        srcPatches = @LibmediainfoSourcePatches)
      discard pkg.library("libMediainfo")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libzen >=0.4.41"
    "zlib >=1.2"
