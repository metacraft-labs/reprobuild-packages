## nInvaders built from its upstream release.
##
## nInvaders is a Space Invaders clone for the terminal, built on ncurses.
##
## The fetch pins 0.1.1, the project's last release on SourceForge. The
## SHA-256 is computed over the bytes downloaded from SourceForge; those
## bytes match the MD5 SourceForge publishes for the file
## (97b2c3fb082241ab5c56ab728522622b). Build status: not built.
##
## The project ships a plain Makefile with no configure step and no install
## target. The make variables:
##
## * `LIBS=-lncursesw -ltinfow` links the catalog's ncurses, the
##   wide-character build with a separate terminfo library, which installs
##   no `libncurses.so`.
## * `-std=gnu17` keeps the 2003 sources' unprototyped function
##   declarations valid: under GCC 15's default C23 the timer handler no
##   longer converts to a signal handler.
## * `-fcommon` accepts the global variables the headers define, which GCC
##   10 and later reject by default.
##
## The source patch appends an install target that installs the program as
## `ninvaders`, the name Nixpkgs and Debian install it under. This release
## keeps high scores in memory only, so it writes no score file.
##
## Nixpkgs (`pkgs/by-name/ni/ninvaders`) builds 0.1.2 from a community
## fork on GitHub, which adds a CMake build and bug fixes but writes its
## high-score file into the current working directory. Its tag archive is
## not reachable from the build host this recipe was written on, so the
## recipe keeps the original release. Neither Nixpkgs nor Spack exposes
## build options for this package, so `config:` is empty.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NinvadersVersion* = "0.1.1"
  NinvadersSourceUrl* =
    "https://downloads.sourceforge.net/project/ninvaders/ninvaders/" &
      NinvadersVersion & "/ninvaders-" & NinvadersVersion & ".tar.gz"
  NinvadersSourceHash* =
    "bfbc5c378704d9cf5e7fed288dac88859149bee5ed0850175759d310b61fd30b"
  NinvadersSourceRepository* = "https://ninvaders.sourceforge.net/"
  NinvadersMakeVars* = [
    "CFLAGS=-O3 -Wall -std=gnu17 -fcommon",
    "LIBS=-lncursesw -ltinfow",
  ]
  NinvadersSourcePatches* = [
    # Upstream's Makefile has no install target; add one that installs the
    # program under its lower-case name.
    "grep -q '^install:' ./src/Makefile || printf '\\ninstall: nInvaders\\n" &
      "\\tmkdir -p $(DESTDIR)/usr/bin\\n" &
      "\\tcp -f nInvaders $(DESTDIR)/usr/bin/ninvaders\\n' >> ./src/Makefile",
  ]
  NinvadersNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "grep",
    "mkdir",
    "cp",
  ]
  NinvadersBuildDeps* = [
    "ncurses >=6.0",
  ]

package ninvadersSource:
  versions:
    "0.1.1":
      sourceRevision = NinvadersVersion
      sourceUrl = NinvadersSourceUrl
      sourceRepository = NinvadersSourceRepository

  fetch:
    url: NinvadersSourceUrl
    sha256: NinvadersSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The source patch checks the Makefile with grep before appending the
    ## install target, which runs mkdir and cp.
    "grep"
    "mkdir"
    "cp"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable ninvaders:
    discard

  build:
    setCurrentOwningPackageOverride("ninvadersSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @NinvadersMakeVars,
        skipConfigure = true,
        srcPatches = @NinvadersSourcePatches)
      discard pkg.executable("ninvaders")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
