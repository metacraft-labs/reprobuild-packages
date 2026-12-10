## nSnake built from its upstream release.
##
## nSnake is the classic snake game for the terminal, built on ncurses.
##
## The fetch pins the 3.0.1 release tarball, which upstream publishes on
## SourceForge as well as tagging it on GitHub. The SHA-256 is computed
## over the bytes downloaded from SourceForge; those bytes match the MD5
## SourceForge publishes for the file (bcd9b6ff899426ac81b2498f0483ddff).
## Build status: not built.
##
## The project ships a plain Makefile with no configure step; its install
## target honours `PREFIX` and `DESTDIR`. The make variables:
##
## * `LDFLAGS=-lncursesw -ltinfow` replaces upstream's `-lncurses`: the
##   catalog's ncurses is the wide-character build with a separate terminfo
##   library and installs no `libncurses.so`.
## * `DATE=Aug2014` fixes the build date that `--version`, `--help` and the
##   man page print to the release's month, instead of the month of the
##   build, so two builds of the same source produce the same bytes.
##
## The game keeps its settings and scores per user in
## `~/.local/share/nsnake/`; the levels it ships are installed in
## `/usr/share/games/nsnake/levels`, where it looks for them.
##
## Nixpkgs (`pkgs/by-name/ns/nsnake`) builds the same release from the
## GitHub tag with `PREFIX` set; the recipe adds the two variables above.
## Neither Nixpkgs nor Spack exposes build options for this package, so
## `config:` is empty.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NsnakeVersion* = "3.0.1"
  NsnakeSourceUrl* =
    "https://downloads.sourceforge.net/project/nsnake/GNU-Linux/nsnake-" &
      NsnakeVersion & ".tar.gz"
  NsnakeSourceHash* =
    "e0a39e0e188a6a8502cb9fc05de3fa83dd4d61072c5b93a182136d1bccd39bb9"
  NsnakeSourceRepository* = "https://github.com/alexdantas/nSnake"
  NsnakeMakeVars* = [
    "PREFIX=/usr",
    "LDFLAGS=-lncursesw -ltinfow",
    "DATE=Aug2014",
  ]
  NsnakeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "find",
    "sed",
  ]
  NsnakeBuildDeps* = [
    "ncurses >=6.0",
  ]

package nsnakeSource:
  versions:
    "3.0.1":
      sourceRevision = "v" & NsnakeVersion
      sourceUrl = NsnakeSourceUrl
      sourceRepository = NsnakeSourceRepository

  fetch:
    url: NsnakeSourceUrl
    sha256: NsnakeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile lists its sources with find and fills in the man page
    ## with sed.
    "find"
    "sed"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable nsnake:
    discard

  build:
    setCurrentOwningPackageOverride("nsnakeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @NsnakeMakeVars,
        skipConfigure = true)
      discard pkg.executable("nsnake")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
