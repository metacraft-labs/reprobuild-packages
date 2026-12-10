## cbonsai built from its upstream release.
##
## cbonsai grows a random bonsai tree in the terminal with ncurses
## (`-l` animates the growth, `-p` prints the finished tree and exits,
## `-S` runs it as a screensaver).
##
## ## Source and digest
##
## 1.4.2 is upstream's newest release. Upstream tags releases on GitLab and
## publishes no release assets or checksums, so the source is GitLab's
## archive of the v1.4.2 tag, the archive Nixpkgs also fetches. The SHA-256
## below was computed over the bytes downloaded from that URL when this
## recipe was written (2026-12-10, 24,393 bytes).
##
## Build status: built in the cloud sandbox (V2).
##
## ## Build
##
## A plain POSIX Makefile with no configure step, built as Nixpkgs builds it:
## `CC` names the compiler and `PREFIX` the install prefix. The Makefile asks
## pkg-config for `ncursesw` and `panelw` and otherwise links
## `-lncursesw -ltinfo -lpanelw`; the ncurses recipe here installs no
## pkg-config files and names its terminfo library `tinfow`, so `LDLIBS`
## names the three libraries on the command line. The man page needs scdoc,
## which this catalog does not package yet, so it is skipped, as the
## Makefile allows; the bash completion is installed (`WITH_BASH=1`, the
## upstream default). Neither Nixpkgs nor Spack exposes options for cbonsai.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CbonsaiVersion* = "1.4.2"
  CbonsaiSourceUrl* =
    "https://gitlab.com/jallbrit/cbonsai/-/archive/v" & CbonsaiVersion &
      "/cbonsai-v" & CbonsaiVersion & ".tar.gz"
  CbonsaiSourceHash* =
    "75cf844940e5ef825a74f2d5b1551fe81883551b600fecd00748c6aa325f5ab0"
  CbonsaiSourceRepository* = "https://gitlab.com/jallbrit/cbonsai"
  CbonsaiMakeVars* = [
    "PREFIX=/usr",
    "CC=gcc",
    "LDLIBS=-lpanelw -lncursesw -ltinfow",
  ]
  CbonsaiNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  CbonsaiBuildDeps* = [
    "ncurses >=6.0",
  ]

package cbonsaiSource:
  versions:
    "1.4.2":
      sourceRevision = "v" & CbonsaiVersion
      sourceUrl = CbonsaiSourceUrl
      sourceRepository = CbonsaiSourceRepository

  fetch:
    url: CbonsaiSourceUrl
    sha256: CbonsaiSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile queries it for the ncurses flags.
    "pkg-config"

  buildDeps:
    ## `libncursesw`, `libpanelw` and `libtinfow`.
    "ncurses >=6.0"

  config:
    discard

  executable cbonsai:
    discard

  build:
    setCurrentOwningPackageOverride("cbonsaiSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @CbonsaiMakeVars,
        skipConfigure = true)
      discard pkg.executable("cbonsai")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
