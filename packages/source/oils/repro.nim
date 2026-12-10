## Oils, the OSH and YSH shells, from upstream's C++ release tarball.
##
## Oils is written in typed Python that upstream translates to C++ before
## each release; `oils-for-unix-<version>.tar.gz` carries the generated C++,
## so building it needs a C++ compiler and a POSIX shell but no Python. The
## build is upstream's three shell scripts: `configure` detects GNU readline
## and writes `_build/detected-config.sh`, `_build/oils.sh` compiles the one
## `oils-for-unix` binary and strips it, and `install` copies the stripped
## binary, its `osh` and `ysh` links and the `osh.1` man page under
## `DESTDIR`.
##
## The scripts build in place and have no separate build directory, so the
## build runs on a copy of the source inside `$out` and installs with the
## FHS prefix `/usr` through `DESTDIR`, exposing the staged tree at the
## output root as the catalog's perl recipe does. Choices beyond upstream's
## defaults:
##
## - `--with-readline` makes `configure` fail rather than quietly build a
##   shell without line editing when the catalog's readline does not link.
##   The `readline` configurable (default on) mirrors Nixpkgs' `withReadline`;
##   turned off, `--without-readline` is passed instead.
## - `--without-systemtap-sdt`, so the binary does not depend on whether the
##   build host happens to have `sys/sdt.h`.
## - The compilers are named, `gcc` for configure's probes and `g++` for the
##   build, instead of whatever `cc` and `c++` resolve to.
## - `-ffile-prefix-map` maps the build directory to `.`: the optimized
##   variant keeps assertions, whose messages carry header paths that
##   `_build/oils.sh` makes absolute with `-I`.
##
## Nixpkgs (`pkgs/by-name/oi/oils-for-unix`, at 0.38.0) runs the same three
## scripts with `--with-readline --readline=<readline>`; the explicit
## directory is left out here because `configure` skips its
## `--with-readline` check when one is given, and the engine already puts
## the catalog's readline on the compiler's search paths. Spack has no Oils
## package.
##
## Digest: the SHA-256 upstream publishes on its 0.38.0 release page, matching
## the bytes downloaded on 2026-12-10. Not built.

import repro_project_dsl

const
  OilsVersion* = "0.38.0"
  OilsSourceUrl* =
    "https://oils.pub/download/oils-for-unix-" & OilsVersion & ".tar.gz"
  OilsSourceHash* =
    "a33453722819b55ee552bfd7f3c2bab8f1940def55d5c8b46af16ce95bdf8803"
  OilsSourceRepository* = "https://github.com/oils-for-unix/oils"
  OilsReadlineConfigKey* = "package.oilsSource.readline"
  OilsBuildDir* = "$out/.oils-build"
  OilsStageDir* = "$out/.oils-stage"
  OilsBinary* = "_bin/g++-opt-sh/oils-for-unix.stripped"
  OilsNativeBuildDeps* = [
    "gcc >=11",
    "sh",
    "mkdir",
    "cp",
    "rm",
  ]
  OilsBuildDeps* = [
    "readline",
    "ncurses",
  ]
  OilsRuntimeDeps* = [
    "readline",
  ]

proc oilsReadlineRequested*(): bool =
  ## Whether this build links GNU readline: the `readline` configurable,
  ## on unless overridden.
  readConfigurable[bool](OilsReadlineConfigKey)

func oilsConfigureCommand*(readline: bool): string =
  ## Upstream's `configure`, run in the build copy.
  "cd " & OilsBuildDir & " && sh ./configure --prefix=/usr " &
    "--cxx-for-configure=gcc " &
    (if readline: "--with-readline" else: "--without-readline") &
    " --without-systemtap-sdt"

package oilsSource:
  versions:
    "0.38.0":
      sourceRevision = OilsVersion
      sourceUrl = OilsSourceUrl
      sourceRepository = OilsSourceRepository

  fetch:
    url: OilsSourceUrl
    sha256: OilsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    # g++ compiles the generated C++, gcc runs configure's probes, and the
    # toolchain's strip produces the installed binary.
    "gcc >=11"
    "sh"
    "mkdir"
    "cp"
    "rm"

  buildDeps:
    "readline"
    # libreadline records the terminfo library as a shared-library
    # dependency, which must resolve when the shell links.
    "ncurses"

  config:
    ## Link GNU readline for interactive line editing, like Nixpkgs'
    ## `withReadline`. Off builds the shells without line editing.
    readline: bool = true

  executable `oils-for-unix`:
    build:
      shell "rm -rf " & OilsBuildDir & " " & OilsStageDir & " && mkdir -p " &
        OilsBuildDir & " && cp -a $extracted/. " & OilsBuildDir & "/"
      shell oilsConfigureCommand(oilsReadlineRequested())
      shell "cd " & OilsBuildDir & " && CXXFLAGS=\"-ffile-prefix-map=$PWD=.\" " &
        "sh _build/oils.sh --cxx g++"
      shell "cd " & OilsBuildDir & " && DESTDIR=" & OilsStageDir &
        " sh ./install " & OilsBinary
      shell "cp -a " & OilsStageDir & "/usr/. $out/ && rm -rf " &
        OilsStageDir & " " & OilsBuildDir
      shell "test -L $out/bin/osh && test -L $out/bin/ysh && " &
        "test -f $out/share/man/man1/osh.1"
      shell "$out/bin/osh -c 'echo osh-ok' && $out/bin/ysh -c 'echo ysh-ok'"

  runtimeDeps:
    "readline"
