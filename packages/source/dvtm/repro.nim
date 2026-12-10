## `dvtm` from source: the dynamic virtual terminal manager
## (martanne/dvtm).
##
## dvtm tiles several shells or programs inside one terminal, after the
## dwm window manager. It is C on top of ncurses' wide-character API,
## built by a plain Makefile with no configure step: the build settings
## live in `config.mk` and the key bindings and layouts in `config.def.h`,
## which the Makefile copies to `config.h`.
##
## ## What the version pins
##
## 0.15, the latest release (tag `v0.15`, commit `7e39b348`). Upstream's
## master has moved on since without a newer release.
##
## ## Where the digest comes from
##
## Upstream publishes no checksum file. The SHA-256 is of the release
## tarball as downloaded from the project page (2026-12-10); it is the
## digest nixpkgs pins for the same URL. The same bytes carry upstream's
## OpenBSD signify signature (`dvtm-0.15.tar.gz.sig`), which verifies
## against the author's signify key (keynum `5b0daf782c29dd2f`, published
## in the vis editor's `CHANGELOG.md`). Built in the cloud sandbox (V2):
## a `--tool-provisioning=path` build with
## `--tool-provisioning-for ncurses=from-source`, so it linked against
## `packages/source/ncurses` (and ran that recipe's `tic`), both built
## with GCC 14 because that ncurses recipe's C++ binding does not
## compile with GCC 15.2. In a pseudo-terminal dvtm drew its client's
## output, the client saw `TERM=dvtm-256color` with 256 colours from the
## compiled entry, and Ctrl-g q q exited 0.
##
## ## How it is built
##
## `make` with `PREFIX=/usr`, `CC=gcc` and `LIBS`, then `make install`
## into the staging root. `config.mk` appends its `-std=c99`, feature-test
## macros and `-DVERSION` to `CFLAGS`, and `${LIBS}` to `LDFLAGS`, with
## `+=`, so neither is passed on the command line. `LIBS` is upstream's
## (`-lc -lutil -lncursesw`) plus `-ltinfow`: the catalog's ncurses splits
## the terminfo-level symbols dvtm uses (`stdscr`, `curs_set`, `keypad`,
## `acs_map`, ...) into `libtinfow`, which a modern linker wants named.
##
## Upstream's install strips the binary, installs it and the `dvtm-status`
## helper script, writes the man page through `sed`, and compiles
## `dvtm.info` with `tic` into `share/terminfo` under the staging root.
## Those entries (`dvtm`, `dvtm-256color`) are what dvtm sets `TERM` to for
## the programs it runs, so they are part of the package.
##
## ## Prior art
##
## nixpkgs (`dvtm`) builds the same release from the same tarball, with
## ncurses as a build input and, for `tic`, as a native one; this recipe
## declares `ncurses` and `tic` the same way. Where it differs:
##
## * nixpkgs applies upstream pull request #69 (a self-pipe instead of
##   `pselect` for SIGCHLD/SIGWINCH), which fixes dvtm on macOS, whose
##   `pselect` is broken. Linux's is not, and the patch applies to 0.15 only
##   with fuzz, so it is not carried.
## * nixpkgs passes `TERMINFO=$out/share/terminfo`, which is `config.mk`'s
##   own default under the staging root, and creates that directory before
##   installing, because its man pages go to another output and nothing
##   else creates `share/`. Here the man page install creates `usr/share`
##   first, and `tic` creates `terminfo` itself.
## * nixpkgs' `customConfig` option (a replacement `config.h`, none by
##   default) is not mirrored: the recipe builds upstream's `config.def.h`,
##   which is that option's default.
##
## Spack has no dvtm package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DvtmVersion* = "0.15"
  DvtmSourceUrl* =
    "https://www.brain-dump.org/projects/dvtm/dvtm-0.15.tar.gz"
  DvtmSourceSha256* =
    "8f2015c05e2ad82f12ae4cf12b363d34f527a4bbc8c369667f239e4542e1e510"
  DvtmMakeVars* = [
    "PREFIX=/usr",
    "CC=gcc",
    "LIBS=-lc -lutil -lncursesw -ltinfow",
  ]

package dvtmSource:
  versions:
    "0.15":
      sourceRevision = "v" & DvtmVersion
      sourceUrl = DvtmSourceUrl
      sourceRepository = "https://github.com/martanne/dvtm"

  fetch:
    url: DvtmSourceUrl
    sha256: DvtmSourceSha256
    # The tarball wraps its tree in one `dvtm-0.15/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # `make install` compiles dvtm's terminfo entries.
    "tic"
    # What else upstream's `install` target runs.
    "strip"
    "sed"
    "mkdir"
    "cp"
    "chmod"
    "rm"

  buildDeps:
    # `<curses.h>` and the wide-character libraries.
    "ncurses >=6.0"

  config:
    discard

  executable dvtm:
    discard

  build:
    setCurrentOwningPackageOverride("dvtmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # No configure step: these become `make` command-line variables.
        configureOptions = @DvtmMakeVars,
        skipConfigure = true,
      )
      discard pkg.executable("dvtm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
