## `angband` from source: Angband, the Tolkien-themed roguelike
## (angband/angband), with its curses front end only.
##
## Angband is a single-player dungeon crawl a hundred levels deep to
## Morgoth. It is C99, configured by Autoconf and built by its own
## `buildsys` Makefiles, which live in the source tree only, so the build
## runs in place.
##
## ## What the version pins
##
## 4.2.6, the latest release (tag `4.2.6`, released 2025-12-15).
##
## ## Where the digest comes from
##
## The release tarball attached to the GitHub release, which carries the
## generated `configure` script. Upstream publishes no checksum; the
## SHA-256 is of the tarball as downloaded here (2026-12-10). Upstream
## publishes no Linux binary, so no archive arm is pinned. Not built (V2)
## in the cloud sandbox when this recipe was written; see the commit that
## adds it for its build status.
##
## ## How it is built
##
## `./configure --prefix=/usr --bindir=/usr/bin --disable-x11
## ac_cv_path_NCURSES_CONFIG=no`, then `make` and `make install` into the
## staging root:
##
## * curses is upstream's default front end. Configure would take its curses
##   flags from the first `ncursesw6-config` on `PATH`, which can be the build
##   host's (one asks for `-ltinfo`, which the catalog does not install);
##   `ac_cv_path_NCURSES_CONFIG=no` skips that search, so configure links
##   `ncursesw` and finds `keypad` in `tinfow`, the catalog's libraries.
##   Configure only warns when it cannot use curses, so the recipe checks
##   that the generated `src/autoconf.h` defines `USE_GCU` before it builds.
## * `--disable-x11` turns off the X11 front end, which upstream enables
##   when it finds the X libraries. SDL and SDL2 are off by default. The
##   command-line spoiler front end (`-mspoil`), on by default, is kept.
## * `--bindir=/usr/bin`, since configure otherwise moves the binary to
##   `games/`. Game data and preference files go to `/usr/etc/angband`
##   (upstream's `sysconfdir` default under the prefix) and the rest of
##   `lib/` to `/usr/share/angband`; players' saves and scores go to
##   `~/.angband/Angband` (upstream's default private directories).
## * The borg (an automatic player for testing, on by default) records
##   the compile date with `__DATE__`, so `SOURCE_DATE_EPOCH` is set to
##   2025-12-16T05:59:18Z, the newest timestamp in the release tarball.
##
## `CFLAGS` is not passed to `make`: `src/Makefile` appends its own
## `-std=c99`. The install also copies the tiles, fonts, sounds and icons
## that only the graphical front ends use, as upstream's install always
## does.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/an/angband`) builds the same release with ncurses
## and `bindir=$(out)/bin` at install time, as here. Where it differs:
##
## * It fetches the git tag, which has no `configure`, and regenerates it
##   with `autoreconfHook`; the release tarball ships one.
## * Its `enableSdl2` argument (off by default, adding `--enable-sdl2` and
##   the SDL2 libraries) is not mirrored: SDL2 and its image, mixer and
##   font libraries are not in the catalog.
## * It leaves the X11 front end to autodetection; this recipe disables it
##   so the build stays curses-only whatever the build host has.
##
## Spack has no Angband package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AngbandVersion* = "4.2.6"
  AngbandSourceUrl* =
    "https://github.com/angband/angband/releases/download/4.2.6/Angband-4.2.6.tar.gz"
  AngbandSourceSha256* =
    "8c0ffa2b85d74bd0cc273752f61c0440dba93323cd790be460f90c8dced7cbf4"
  AngbandSourceDateEpoch* = "1765864758"
    ## 2025-12-16T05:59:18Z, the newest file in the release tarball.
  AngbandConfigureOptions* = [
    "--bindir=/usr/bin",
    "--disable-x11",
    # Link the catalog's ncursesw and tinfow, never the curses flags of a
    # build host's `ncursesw6-config`.
    "ac_cv_path_NCURSES_CONFIG=no",
  ]
  AngbandCursesCheck* =
    "grep -q '^#define USE_GCU 1' src/autoconf.h"

package angbandSource:
  versions:
    "4.2.6":
      sourceRevision = AngbandVersion
      sourceUrl = AngbandSourceUrl
      sourceRepository = "https://github.com/angband/angband"

  fetch:
    url: AngbandSourceUrl
    sha256: AngbandSourceSha256
    # The tarball wraps its tree in one `Angband-4.2.6/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "make"
    "gcc >=11"
    # The curses check after configure.
    "grep"

  buildDeps:
    # `<curses.h>` and the wide-character libraries.
    "ncurses >=6.0"

  config:
    discard

  executable angband:
    discard

  build:
    setCurrentOwningPackageOverride("angbandSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # Upstream's Makefiles are not generated, so configure and make run
        # in the source tree.
        buildDir = "src",
        configureOptions = @AngbandConfigureOptions,
        postConfigureCommands = @[AngbandCursesCheck],
        configureOutputFiles = @["mk/buildsys.mk", "mk/extra.mk",
                                 "src/autoconf.h"],
        extraEnv = @[("SOURCE_DATE_EPOCH", AngbandSourceDateEpoch)],
      )
      discard pkg.executable("angband")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
