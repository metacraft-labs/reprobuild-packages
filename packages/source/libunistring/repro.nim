## GNU libunistring, the Unicode string library, built from the upstream
## release tarball.
##
## libunistring gives C programs Unicode character properties, display
## widths, case mapping, normalization and line and word breaking. lnav
## requires it: its configure stops without `uc_width` and `uniwidth.h`.
##
## Version 1.5 (2026-10-17), the latest stable release. The SHA-256 below was
## computed over the tarball downloaded from ftp.gnu.org. Its detached
## signature (`libunistring-1.5.tar.xz.sig`) verifies against the GNU keyring
## with the maintainer's key, and Spack's `libunistring` package records the
## same digest for 1.5.
##
## Build status: built in the cloud sandbox (V2). `repro build
## packages/source/libunistring --tool-provisioning=path` succeeded, and a
## program linked against the installed `libunistring.so.5` reported
## version 1.5 and the expected display width of a UTF-8 string.
##
## Prior art: nixpkgs `pkgs/development/libraries/libunistring` (1.4.2) and
## Spack `libunistring`. Neither passes a feature switch on Linux, where glibc
## supplies iconv; nixpkgs' `--with-libiconv-prefix` matters only off Linux.
## Like nixpkgs, this builds the shared library only.
##
## nixpkgs and Spack build in the source tree. This recipe builds out of
## tree, where `lib/Makefile` still rewrites `lib/libunistring.sym` in the
## source directory: the file depends on headers generated in the build
## directory, which are always newer. The rewritten file is identical, but
## the write lands in the source tree, so the build allows source writes,
## as alsa-lib's does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibunistringVersion* = "1.5"
  LibunistringSourceUrl* =
    "https://ftp.gnu.org/gnu/libunistring/libunistring-" &
      LibunistringVersion & ".tar.xz"
  LibunistringSourceHash* =
    "fe89007a8a414ae4790b816b86859e877d3ab135db3c37f06541ff7e85ac344b"
  LibunistringSourceRepository* =
    "https://git.savannah.gnu.org/git/libunistring.git"
  LibunistringConfigureOptions* = [
    "--disable-static",
  ]
  LibunistringNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "cmp",
    "diff",
  ]

package libunistringSource:
  versions:
    "1.5":
      sourceRevision = "v1.5"
      sourceUrl = LibunistringSourceUrl
      sourceRepository = LibunistringSourceRepository

  fetch:
    url: LibunistringSourceUrl
    sha256: LibunistringSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The generated configure and config.status run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"

  config:
    discard

  library libunistring:
    ## `libunistring.so.5` and its headers (`unistr.h`, `uniwidth.h`,
    ## `unictype.h`, ... and `unistring/`).
    discard

  build:
    setCurrentOwningPackageOverride("libunistringSource")
    try:
      # make rewrites lib/libunistring.sym under the source directory even
      # in this out-of-tree build (see the header).
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = @LibunistringConfigureOptions,
        allowSourceWrites = true)
      discard pkg.library("libunistring")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
