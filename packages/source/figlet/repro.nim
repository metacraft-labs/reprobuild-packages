## figlet built from its upstream release tarball.
##
## figlet prints text in large letters made of ordinary characters. It
## installs `figlet`, the `chkfont` font checker, the `figlist` and
## `showfigfonts` scripts, and the release's fonts into `share/figlet`,
## the font directory compiled into the binary.
##
## ## Source and digest
##
## 2.2.5 is upstream's newest release. Upstream distributes it only from
## ftp.figlet.org over FTP, which the fetch's curl does not reach from every
## build host, so the fetch pins Debian's copy of the unmodified release
## tarball, `figlet_2.2.5.orig.tar.gz`. Upstream publishes no checksum: the
## SHA-256 below was computed over the bytes downloaded from that URL when
## this recipe was written (2026-12-10, 233,201 bytes). It is also the digest
## Debian's `figlet_2.2.5-3.1.dsc` lists for the file and the one Nixpkgs
## records for `ftp://ftp.figlet.org/pub/figlet/program/unix/figlet-2.2.5.tar.gz`,
## which shows the two files are the same.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Build
##
## The project is a plain Makefile with no configure step. The variables
## follow Nixpkgs (`prefix`, and `CC` and `LD` naming the compiler) and
## Spack (fonts in `share/figlet`), with the manual pages under
## `share/man` instead of the Makefile's `$(prefix)/man`. figlet links only
## the C library.
##
## Not mirrored from Nixpkgs: its two patches (a musl prototype fix and a
## Darwin `unistd.h` include, neither of which a glibc build needs) and the
## `contributed.tar.gz` font collection, which is served only over FTP.
## Neither Nixpkgs nor Spack exposes options for figlet.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FigletVersion* = "2.2.5"
  FigletSourceUrl* =
    "https://deb.debian.org/debian/pool/main/f/figlet/figlet_" &
      FigletVersion & ".orig.tar.gz"
  FigletSourceHash* =
    "bf88c40fd0f077dab2712f54f8d39ac952e4e9f2e1882f1195be9e5e4257417d"
  FigletSourceRepository* = "https://github.com/cmatsuoka/figlet"
  FigletMakeVars* = [
    "prefix=/usr",
    "MANDIR=/usr/share/man",
    "CC=gcc",
    "LD=gcc",
  ]
  FigletNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]
  FigletExecutables* = [
    "figlet",
    "chkfont",
    "figlist",
    "showfigfonts",
  ]

package figletSource:
  versions:
    "2.2.5":
      sourceRevision = FigletVersion
      sourceUrl = FigletSourceUrl
      sourceRepository = FigletSourceRepository

  fetch:
    url: FigletSourceUrl
    sha256: FigletSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    discard

  executable figlet:
    discard
  executable chkfont:
    discard
  executable figlist:
    ## A shell script that lists the installed fonts.
    discard
  executable showfigfonts:
    ## A shell script that prints a sample of every installed font.
    discard

  build:
    setCurrentOwningPackageOverride("figletSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @FigletMakeVars,
        skipConfigure = true)
      for name in FigletExecutables:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
