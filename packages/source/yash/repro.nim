## yash, Yet Another SHell, from upstream's release tarball.
##
## yash is a POSIX-conforming shell written in C99 with its own line editor.
## Its build is a hand-written POSIX `configure` and a POSIX `Makefile`: the
## release tarball, unlike the tag archive, already carries the formatted
## manuals and the compiled message catalogs, so neither asciidoc nor the
## gettext tools are needed. `configure` rejects options it does not know
## and builds in place, so the build runs on a copy of the source inside
## `$out` and installs with the FHS prefix `/usr` through `DESTDIR`, exposing
## the staged tree at the output root as the catalog's perl recipe does.
##
## - `--with-term-lib=tinfow`: the line editor needs the terminfo functions
##   (`setupterm`, `tigetstr`, `tputs`, ...), which the catalog's ncurses
##   builds into a separate wide-character `libtinfow`; upstream's default
##   search list (`tinfo curses ncurses ncursesw`) finds none of them.
## - `CC=gcc` names the compiler instead of upstream's search for `c99`.
## - `CFLAGS` keeps upstream's default `-O1 -g` and adds `-ffile-prefix-map`
##   so the debug information does not carry the build directory.
##
## Message catalogs stay enabled (glibc provides gettext), as do the manuals,
## and the data directory (`/usr/share/yash`, completion and initialization
## scripts) is compiled in as upstream configures it.
##
## Nixpkgs (`pkgs/by-name/ya/yash`, at 2.61) builds the tag archive against
## ncurses with asciidoc and gettext to regenerate the manuals and catalogs,
## and sets no configure flags or options. Spack has no yash package.
##
## Digest: upstream publishes no checksum, so this is the SHA-256 of the
## release asset downloaded on 2026-12-10; FreeBSD's, OpenBSD's, Homebrew's
## and Void Linux's records of `yash-2.61.tar.xz` carry the same value.
## Not built.

import repro_project_dsl

const
  YashVersion* = "2.61"
  YashSourceUrl* =
    "https://github.com/magicant/yash/releases/download/" & YashVersion &
      "/yash-" & YashVersion & ".tar.xz"
  YashSourceHash* =
    "a214966f4ff8b293aa5521a4d3ef6e87d707579eee616aa2f8218edaa920d447"
  YashSourceRepository* = "https://github.com/magicant/yash"
  YashBuildDir* = "$out/.yash-build"
  YashStageDir* = "$out/.yash-stage"
  YashConfigure* =
    "cd " & YashBuildDir & " && sh ./configure --prefix=/usr " &
      "--with-term-lib=tinfow CC=gcc " &
      "CFLAGS=\"-O1 -g -ffile-prefix-map=$PWD=.\""
  YashNativeBuildDeps* = [
    "gcc >=11",
    "make",
    "sh",
    "sed",
    "grep",
    "mkdir",
    "cp",
    "rm",
  ]
  YashBuildDeps* = [
    "ncurses",
  ]
  YashRuntimeDeps* = [
    "ncurses",
  ]

package yashSource:
  versions:
    "2.61":
      sourceRevision = YashVersion
      sourceUrl = YashSourceUrl
      sourceRepository = YashSourceRepository

  fetch:
    url: YashSourceUrl
    sha256: YashSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make"
    # configure's probes and the Makefile's rules.
    "sh"
    "sed"
    "grep"
    "mkdir"
    "cp"
    "rm"

  buildDeps:
    # The line editor's terminfo functions, from libtinfow.
    "ncurses"

  executable yash:
    build:
      shell "rm -rf " & YashBuildDir & " " & YashStageDir & " && mkdir -p " &
        YashBuildDir & " && cp -a $extracted/. " & YashBuildDir & "/"
      shell YashConfigure
      shell "cd " & YashBuildDir & " && make"
      shell "cd " & YashBuildDir & " && make install DESTDIR=" & YashStageDir
      shell "cp -a " & YashStageDir & "/usr/. $out/ && rm -rf " &
        YashStageDir & " " & YashBuildDir
      shell "test -f $out/share/yash/initialization/default && " &
        "test -f $out/share/man/man1/yash.1"
      shell "$out/bin/yash -c 'echo yash-ok'"

  runtimeDeps:
    "ncurses"
