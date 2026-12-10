## JOE (Joe's Own Editor) built from its upstream release tarball.
##
## JOE is the modeless terminal editor with WordStar-style keys (`joe`) and
## Emacs-, Pico- and WordStar-flavoured personalities (`jmacs`, `jpico`,
## `jstar`, `rjoe`), which upstream installs as symlinks to `joe`.
##
## ## Source and digest
##
## Release 4.8, upstream's SourceForge release tarball. Its SHA-256 is the
## one SourceForge publishes for the file in the project's files listing;
## Debian's `joe_4.8-1.dsc` records the same digest for the identical
## `joe_4.8.orig.tar.gz`, Nixpkgs pins the same bytes, and the file
## downloaded on 2026-12-10 hashes to it.
##
## ## Build
##
## Autotools, with upstream's shipped `configure`. JOE links a terminal
## capability library only for terminfo lookups (`tgetent` and friends) and
## otherwise draws the screen itself. Its configure searches `ncurses`,
## `curses` and `termcap` for `tgetflag`; the catalog's ncurses provides
## those entry points in `libtinfow` instead, so `LIBS=-ltinfow` makes the
## search succeed without a library name, the way the nano recipe links.
## Debian builds against ncurses the same way; without it JOE falls back
## to its built-in termcap reader. There is no gettext: JOE reads its own
## `.po` files at run time.
##
## Prior art: Nixpkgs (`pkgs/by-name/jo/joe`) uses the same tarball and a
## plain configure with no build inputs (a macOS-only patch); Spack has no
## package. Neither exposes build options, so this recipe has none.
##
## Built: not built. The cloud sandbox could not provision its ncurses
## build dependency, so the first build of this recipe is the fleet's.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JoeVersion* = "4.8"
  JoeSourceUrl* =
    "https://downloads.sourceforge.net/project/joe-editor/JOE%20sources/joe-" &
      JoeVersion & "/joe-" & JoeVersion & ".tar.gz"
  JoeSourceHash* =
    "6995b28ee20dcdbbcb5a45a4c110642dc96d67748aea27450c74cdb4dd07cc20"
  JoeSourceRepository* = "https://github.com/joe-editor/joe"
  JoeConfigureOptions* = [
    "LIBS=-ltinfow",
  ]
  JoeNativeBuildDeps* = [
    "awk",
    "grep",
    "sed",
    "make",
    "gcc >=11",
  ]
  JoeBuildDeps* = [
    "ncurses >=6.0",
  ]

package joeSource:
  versions:
    "4.8":
      sourceRevision = "releases/joe-" & JoeVersion
      sourceUrl = JoeSourceUrl
      sourceRepository = JoeSourceRepository

  fetch:
    url: JoeSourceUrl
    sha256: JoeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## configure's own probes.
    "awk"
    "grep"
    ## Turns the `rc/*.in` and `man/joe.1.in` templates into the installed
    ## files.
    "sed"
    "make"
    "gcc >=11"

  buildDeps:
    ## libtinfow: the terminfo lookups.
    "ncurses >=6.0"

  config:
    discard

  executable joe:
    ## `usr/bin/joe`, with `jmacs`, `jstar`, `jpico` and `rjoe` symlinked to
    ## it, its rc files, syntax and colour definitions, and man pages.
    discard

  build:
    setCurrentOwningPackageOverride("joeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @JoeConfigureOptions)
      discard pkg.executable("joe")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
