## mg built from its upstream tagged source.
##
## Mg is the small Emacs-compatible editor OpenBSD ships in base; this is
## the portable Linux release maintained at github.com/hboetes/mg, the one
## Debian and Arch package (the other portable fork, github.com/ibara/mg,
## has not tagged a release since 7.3 in 2023).
##
## ## Source and digest
##
## Release 20260719. Upstream publishes tags but no release assets, so the
## fetch pins the GitHub tag archive. Its SHA-256 is the one Debian records
## for the unmodified `mg_20260719.orig.tar.gz` in `mg_20260719-1.dsc`; the
## same digest was computed over that file downloaded on 2026-12-10, whose
## embedded commit id is the tag's (42f8b027), and `git archive` of the tag
## reproduces it byte for byte.
##
## ## Build
##
## No configure step: GNU make reads upstream's hand-written `GNUmakefile`.
## On Linux it asks pkg-config for `libbsd-overlay` (strlcpy, strtonum,
## fparseln, reallocarray) and links `-lutil` for openpty; it refuses to run
## without libbsd. From curses, mg uses only terminfo calls (setupterm,
## tputs, tgoto), so `CURSES_LIBS` names the catalog's terminfo library,
## `libtinfow`, as Debian names `-ltinfo`; the makefile's own probe asks
## pkg-config for `ncurses`, whose `.pc` the catalog's ncurses does not
## install. `INSTALL=install` replaces the makefile's hard-coded
## `/usr/bin/install`. Install puts `usr/bin/mg` and its man page under
## `usr/share/man`, Debian's and Arch's layout.
##
## Prior art: Nixpkgs (`pkgs/by-name/mg/mg`) builds the ibara fork at an
## untagged commit with ncurses and pkg-config; Spack (`mg`) builds ibara's
## 6.6 with ncurses. Neither exposes build options, so this recipe has none.
##
## Built: no `repro build` of this recipe has succeeded yet, for two
## reasons. ncurses: path provisioning has no realization of the ncurses
## library, and the catalog's ncurses recipe failed to build its C++
## binding with GCC 15.3. libbsd: tool resolution stops with "the
## realizations of libbsd for this host name different programs
## (libbsd.so, libbsd-overlay.pc)".

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MgVersion* = "20260719"
  MgSourceRepository* = "https://github.com/hboetes/mg"
  MgSourceUrl* =
    MgSourceRepository & "/archive/refs/tags/" & MgVersion & ".tar.gz"
  MgSourceHash* =
    "8ca736b1e57d9681e7921d37b9cf0282e3098e2929ed37384400c78dae54762d"
  MgMakeVars* = [
    "prefix=/usr",
    "mandir=/usr/share/man",
    "CURSES_LIBS=-ltinfow",
    "INSTALL=install",
  ]
  MgNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "uname",
  ]
  MgBuildDeps* = [
    "ncurses >=6.0",
    "libbsd",
  ]

package mgSource:
  versions:
    "20260719":
      sourceRevision = MgVersion
      sourceUrl = MgSourceUrl
      sourceRepository = MgSourceRepository

  fetch:
    url: MgSourceUrl
    sha256: MgSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The makefile reads libbsd's compile and link flags through
    ## `pkg-config --cflags/--libs libbsd-overlay`.
    "pkg-config"
    ## The makefile picks its platform branch with `uname`.
    "uname"

  buildDeps:
    ## libtinfow: setupterm, tputs and tgoto.
    "ncurses >=6.0"
    "libbsd"

  config:
    discard

  executable mg:
    ## `usr/bin/mg`, and `usr/share/man/man1/mg.1`.
    discard

  build:
    setCurrentOwningPackageOverride("mgSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MgMakeVars,
        skipConfigure = true,
        # GNU make reads `GNUmakefile` before the BSD `Makefile` beside it.
        configureOutputFiles = @["GNUmakefile"])
      discard pkg.executable("mg")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "libbsd"
