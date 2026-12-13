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
## `desktop/Makefile`'s install hook runs
## `update-desktop-database $(desktopdir)` without `$(DESTDIR)`, so it
## would refresh the host's desktop database instead of the staged one; the
## recipe adds `$(DESTDIR)`. The leading `-` still lets the install go on
## when the tool is missing.
##
## The build runs inside the extracted source tree (`buildDir = "src"`, as
## the vim and procps recipes do). Configured from a separate build
## directory, JOE 4.8 fails even with a serial make:
## `joe/util/termidx.c:8: fatal error: types.h: No such file or directory`.
##
## Prior art: Nixpkgs (`pkgs/by-name/jo/joe`) uses the same tarball and a
## plain configure with no build inputs (a macOS-only patch); Spack has no
## package. Neither exposes build options, so this recipe has none.
##
## Built: not with `repro build`. On 2026-12-11 a native build on x86_64
## Linux (GCC 15.3, GNU make 4.4.1, Nixpkgs ncurses 6.6 with `libtinfow`
## linked to its `libncursesw`) repeated this recipe's steps: configure
## with `--prefix=/usr LIBS=-ltinfow` inside the source tree (`tgetflag`:
## "none required"), make with `MAKEFLAGS=-j4`, and install. It installed
## `usr/bin/joe` and its `jmacs`, `jpico`, `jstar` and `rjoe` links. The
## same steps from a separate `build/` directory failed. A `repro build`
## with Nix provisioning (`--tool-provisioning=nix`) on 2026-12-12 stopped
## in configure: the Nix ncurses realization has no `libtinfow`. No
## `repro build` of this recipe has succeeded yet: path provisioning has
## no realization of the ncurses library, and the catalog's ncurses recipe
## failed to build its C++ binding with GCC 15.3.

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
  JoeDesktopDestdirPatch* =
    "sed -i 's|update-desktop-database $(desktopdir)|" &
      "update-desktop-database $(DESTDIR)$(desktopdir)|' " &
      "src/desktop/Makefile.in"
  JoeDesktopDestdirCheck* =
    "grep -qF 'update-desktop-database $(DESTDIR)$(desktopdir)' " &
      "src/desktop/Makefile.in"
    ## Fails the configure step if the patch above stops matching.
  JoeSrcPatches* = [
    JoeDesktopDestdirPatch,
    JoeDesktopDestdirCheck,
  ]
  JoeConfigureOptions* = [
    "LIBS=-ltinfow",
  ]
  JoeBuildDir* = "src"
    ## In-tree: JOE 4.8 does not build outside its source tree.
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
        buildDir = JoeBuildDir,
        configureOptions = @JoeConfigureOptions,
        srcPatches = @JoeSrcPatches)
      discard pkg.executable("joe")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
