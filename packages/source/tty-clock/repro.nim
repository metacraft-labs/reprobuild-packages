## tty-clock built from its upstream release.
##
## tty-clock draws a large digital clock in the terminal with ncurses
## (`-s` adds seconds, `-c` centres it, `-C` picks the colour, `-f` sets the
## date format).
##
## ## Source and digest
##
## 2.3 is upstream's newest release. Upstream tags releases on GitHub and
## attaches no release assets, so the source is the v2.3 tag archive. GitHub's
## archive endpoint did not answer the sandbox this recipe was written in, so
## the fetch pins Debian's copy of that archive, `tty-clock_2.3.orig.tar.gz`
## (tty-clock 2.3-3, Debian 12). Upstream publishes no checksum: the SHA-256
## below was computed over the bytes downloaded from that URL when this
## recipe was written (2026-12-10, 7,764 bytes). It is also the digest
## Debian's `tty-clock_2.3-3.dsc` lists, and Void Linux's source mirror holds
## the same bytes as its copy of `https://github.com/xorg62/tty-clock/archive/v2.3.tar.gz`.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Patch
##
## `patches/tty-clock-2.3-date-format-string.patch` is upstream commit
## 4cfd730 ("always use "%s"-style format for printf()-style functions"),
## backported to 2.3 as Debian 2.3-3 carries it; Nixpkgs applies the same
## commit. Without it the formatted date, which `-f` controls, is passed to
## `mvwprintw` as its format string. It is applied with `git apply` from
## inside the extracted tree, with repository discovery stopped there, and
## skipped when the tree already carries it, so a rerun does not fail.
## Nixpkgs builds an unreleased 2021 snapshot instead of 2.3; Debian 12
## builds 2.3 with this one patch, as this recipe does.
##
## ## Build
##
## A plain Makefile with no configure step. It looks for an
## `ncurses5-config` script and otherwise asks pkg-config for `ncurses`; the
## ncurses recipe here ships neither (it builds the wide-character
## `ncursesw` with a separate `tinfow`), so the link flags are named on the
## command line, and `CFLAGS` keeps upstream's `-Wall -g`. `CC` names the
## compiler, since the Makefile's `CC ?= gcc` never applies (make defines
## `CC`). Neither Nixpkgs nor Spack exposes options for tty-clock.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TtyClockVersion* = "2.3"
  TtyClockSourceUrl* =
    "https://deb.debian.org/debian/pool/main/t/tty-clock/tty-clock_" &
      TtyClockVersion & ".orig.tar.gz"
  TtyClockSourceHash* =
    "343e119858db7d5622a545e15a3bbfde65c107440700b62f9df0926db8f57984"
  TtyClockSourceRepository* = "https://github.com/xorg62/tty-clock"
  TtyClockPatch* = "patches/tty-clock-2.3-date-format-string.patch"
  TtyClockPatchCommand* =
    "( cd ./src && export GIT_CEILING_DIRECTORIES=\"$(dirname \"$PWD\")\" " &
      "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null && " &
      "{ git apply -p1 --reverse --check ../" & TtyClockPatch & " 2>/dev/null || " &
      "git apply -p1 --whitespace=nowarn ../" & TtyClockPatch & "; } )"
  TtyClockMakeVars* = [
    "PREFIX=/usr",
    "CC=gcc",
    "CFLAGS=-Wall -g",
    "LDFLAGS=-lncursesw -ltinfow",
  ]
  TtyClockNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "git",
  ]
  TtyClockBuildDeps* = [
    "ncurses >=6.0",
  ]

package ttyClockSource:
  versions:
    "2.3":
      sourceRevision = "v" & TtyClockVersion
      sourceUrl = TtyClockSourceUrl
      sourceRepository = TtyClockSourceRepository

  fetch:
    url: TtyClockSourceUrl
    sha256: TtyClockSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Applies the vendored upstream patch.
    "git"

  buildDeps:
    ## `libncursesw` and `libtinfow`.
    "ncurses >=6.0"

  config:
    discard

  executable `tty-clock`:
    discard

  build:
    setCurrentOwningPackageOverride("ttyClockSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @TtyClockMakeVars,
        skipConfigure = true,
        srcPatches = @[TtyClockPatchCommand])
      discard pkg.executable("tty-clock")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
