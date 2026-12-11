## mediainfo, MediaArea's command-line tool, built from its source release.
##
## `mediainfo <file>` reports the container, streams, codecs, durations,
## bit rates and tags of audio and video files. It is a thin front end of
## MediaInfoLib (`libmediainfo`), which does the parsing, and is written
## against ZenLib (`libzen`).
##
## ## Source and digest
##
## MediaArea's own source release, `mediainfo_26.10.tar.xz` from
## mediaarea.net. MediaArea publishes no checksum for its source tarballs, so
## the SHA-256 below was computed over bytes downloaded from that URL on
## 2026-12-10. It equals the hash Nixpkgs records for the same file and the
## one Debian records for its unmodified `mediainfo_26.10.orig.tar.xz`.
##
## ## Build shape
##
## The tarball holds the command-line tool and the wxWidgets GUI; only the
## command-line project, `Project/GNU/CLI`, is built. The tarball ships no
## generated `configure`, so the build runs `autoreconf -fi`, and it runs in
## that directory, because `Makefile.am` names its sources and include
## directories relative to it. configure finds MediaInfoLib and ZenLib
## through `pkg-config libmediainfo` and `pkg-config libzen`;
## `libmediainfo.pc` adds `-lz`. Upstream's `configure.ac` would first ask
## `libmediainfo-config` and `libzen-config` scripts found on the PATH,
## which the catalog's libraries do not install; the recipe removes those
## probes, so such scripts on the host are never consulted. `make
## install` installs `bin/mediainfo` only.
##
## ## Options
##
## None. Nixpkgs passes `--with-libmediainfo=<path>`, which this configure
## script does not define and ignores; its `--with-dll` (load MediaInfoLib
## with `dlopen` at run time) and `--enable-staticlibs` stay at their
## defaults, off, here as in Nixpkgs. Spack has no package for MediaInfo.
##
## ## Verification
##
## Not built: the recipe's contract test checks its declarations only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MediainfoVersion* = "26.10"
  MediainfoSourceUrl* =
    "https://mediaarea.net/download/source/mediainfo/" &
      MediainfoVersion & "/mediainfo_" & MediainfoVersion & ".tar.xz"
  MediainfoSourceHash* =
    "82f6bce8e58818509022f0bbcc87fce0c6da21822fb2a2a9573b5e3950d8e5f6"
  MediainfoSourceRepository* = "https://github.com/MediaArea/MediaInfo"
  MediainfoProjectDir* = "src/Project/GNU/CLI"
    ## Upstream's autotools project for the command-line tool inside the
    ## extracted tree; also the build directory.
  MediainfoConfigureAc* = MediainfoProjectDir & "/configure.ac"
  MediainfoSourcePatches* = [
    # Find MediaInfoLib and ZenLib through pkg-config only, never a host
    # `libmediainfo-config` or `libzen-config`.
    "sed -i -e 's/command -v libmediainfo-config/:/' " &
      "-e 's/command -v libzen-config/:/' " & MediainfoConfigureAc,
    "if grep -q 'command -v lib' " & MediainfoConfigureAc &
      "; then exit 1; fi",
  ]
  MediainfoNativeBuildDeps* = [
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
  MediainfoBuildDeps* = [
    "libmediainfo >=26.10",
    "libzen >=0.4.41",
    "zlib >=1.2",
  ]

package mediainfoSource:
  versions:
    "26.10":
      sourceRevision = "v" & MediainfoVersion
      sourceUrl = MediainfoSourceUrl
      sourceRepository = MediainfoSourceRepository

  fetch:
    url: MediainfoSourceUrl
    sha256: MediainfoSourceHash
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
    ## The command-line tool is C++11.
    "gcc >=11"
    ## configure finds MediaInfoLib and ZenLib through pkg-config, and
    ## `configure.ac` calls pkg.m4's `PKG_PROG_PKG_CONFIG`.
    "pkg-config"

  buildDeps:
    "libmediainfo >=26.10"
    ## The tool includes ZenLib's headers and links `libzen.so.0` itself.
    "libzen >=0.4.41"
    ## `libmediainfo.pc` links `-lz`.
    "zlib >=1.2"

  config:
    discard

  executable mediainfo:
    ## `mediainfo [options] <file>...`.
    discard

  build:
    setCurrentOwningPackageOverride("mediainfoSource")
    try:
      let pkg = autotools_package(
        srcDir = "./" & MediainfoProjectDir,
        buildDir = MediainfoProjectDir,
        patchHardcodedFile = true,
        srcPatches = @MediainfoSourcePatches)
      discard pkg.executable("mediainfo")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libmediainfo >=26.10"
    "libzen >=0.4.41"
    "zlib >=1.2"
