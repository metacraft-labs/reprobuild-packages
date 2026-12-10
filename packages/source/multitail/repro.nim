## MultiTail, which follows several log files or command outputs at once
## in split windows, built from the upstream release tag archive.
##
## multitail splits the terminal into windows, one per followed file or
## command, merges files into one window, colours lines by regular
## expression or by built-in schemes, and filters lines in or out.
##
## Version 7.1.6 (tag `7.1.6`, signed by the author, 2026-10-14), the
## latest release. It fixes CVE-2025-70544: commands that `-ex` runs no
## longer receive the matched line as an argument and read it from
## `$MULTITAIL_MATCH` instead. Upstream publishes no checksum, so the
## SHA-256 below was computed over bytes downloaded in this session.
## GitHub's archive URL answers 403 from the sandbox, so the bytes came
## from Alpine's distfiles mirror. They are identical to `git archive
## --prefix=multitail-7.1.6/ 7.1.6 | gzip -n` run on the signed tag, and
## Homebrew and FreeBSD record the same SHA-256.
##
## Build status: not built.
##
## Prior art: nixpkgs `pkgs/by-name/mu/multitail/package.nix` (7.1.6) and
## Spack `multitail` (6.4.2 only, built with the plain Makefile from before
## upstream's CMake build). Like nixpkgs, this builds with CMake against
## ncurses. Differences:
##
## * The release still names itself 7.1.5: its `version` file was not
##   updated for the tag. The build rewrites that file to 7.1.6 first, as
##   Homebrew does, so `multitail -V` reports the release it is.
## * nixpkgs installs only the executable. This installs the man page and
##   the documentation too, through upstream's install rules. It turns off
##   `INSTALL_CONFIG`, which would install the sample configuration as
##   `<prefix>/etc/multitail.conf.new`, a name multitail never reads.
##   Without a configuration file multitail uses its built-in defaults.
## * The configuration path compiled in is `/etc/multitail.conf`
##   (`CMAKE_INSTALL_SYSCONFDIR=/etc`), as Fedora, Alpine and Gentoo build
##   it.
##
## Hermetic configuration: the curses, terminfo, panel and form libraries
## and the curses headers are named in the catalog's ncurses build, so
## CMake never picks up copies installed on the build machine. ccache and
## cppcheck, which the build would otherwise look for and use when
## installed, are turned off.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  MultitailVersion* = "7.1.6"
  MultitailSourceRepository* = "https://github.com/folkertvanheusden/multitail"
  MultitailSourceUrl* =
    MultitailSourceRepository & "/archive/refs/tags/" & MultitailVersion &
      ".tar.gz"
  MultitailSourceHash* =
    "bf614c53c212238bccc86bb7ab220b6b11f3997c1900a5767df4b1a79885f421"
  MultitailNativeBuildDeps* = [
    "cmake >=3.14",
    "ninja >=1.10",
    "gcc >=11",
    "sed",
  ]
  MultitailBuildDeps* = [
    "ncurses >=6.0",
  ]
  MultitailFixedCacheVars* = [
    "CMAKE_INSTALL_SYSCONFDIR=/etc",
    "INSTALL_CONFIG=OFF",
    "USE_CPPCHECK=OFF",
    "CCACHE_EXECUTABLE=OFF",
    "UTF8_SUPPORT=ON",
  ]
  MultitailSourcePatches* = [
    "sed -i 's/^VERSION=7\\.1\\.5$/VERSION=7.1.6/' src/version",
  ]

proc multitailCacheVars*(): seq[string] =
  result = @MultitailFixedCacheVars
  let ncurses = sourcePackageInstallRoot("ncurses") & "/usr"
  result.add("CURSES_INCLUDE_PATH=" & ncurses & "/include")
  result.add("CURSES_INCLUDE_FILE=" & ncurses & "/include/ncurses.h")
  result.add("CURSES_NCURSES_LIBRARY=" & ncurses & "/lib/libncursesw.so")
  result.add("CURSES_EXTRA_LIBRARY=" & ncurses & "/lib/libtinfow.so")
  result.add("CURSES_FORM_LIBRARY=" & ncurses & "/lib/libformw.so")
  result.add("PANEL_LIBRARY=" & ncurses & "/lib/libpanelw.so")

package multitailSource:
  versions:
    "7.1.6":
      sourceRevision = "7.1.6"
      sourceUrl = MultitailSourceUrl
      sourceRepository = MultitailSourceRepository

  fetch:
    url: MultitailSourceUrl
    sha256: MultitailSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.14"
    "ninja >=1.10"
    "gcc >=11"
    ## Rewrites the release's `version` file.
    "sed"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable multitail:
    discard

  build:
    setCurrentOwningPackageOverride("multitailSource")
    try:
      let pkg = cmake_package(srcDir = "./src", generator = "Ninja",
        cacheVars = multitailCacheVars(), allowSourceWrites = true,
        srcPatches = @MultitailSourcePatches)
      discard pkg.executable("multitail")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
