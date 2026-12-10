## `frotz` from source: Frotz, the Z-machine interpreter for Infocom-style
## interactive fiction (DavidGriffith/frotz), with its curses front end.
##
## Frotz runs Z-code story files, versions 1 to 8: the Infocom games and
## most text adventures written with Inform. It is C99 built by a GNU
## Makefile with no configure step.
##
## ## What the version pins
##
## 2.55, the latest release (tag `2.55`, commit `acf20558`, released
## 2025-02-01).
##
## ## Where the digest comes from
##
## The release tarball on the IF Archive, which the GitLab release names as
## frotz's home. The archive's `Master-Index.xml` publishes its MD5 and
## SHA-512; the tarball downloaded here (2026-12-10) matches both, and the
## SHA-256 pinned below is of those bytes. GitLab's own tag archive is
## generated on request and differs (its export-substituted commit hash is
## one character shorter), so it is not used. Not built (V2) in the cloud
## sandbox when this recipe was written; see the commit that adds it for
## its build status.
##
## ## How it is built
##
## `make` and `make install` (upstream's default `curses` goal and its
## `install_frotz`), with these command-line variables:
##
## * `SOUND_TYPE=none`: no audio. The Makefile then writes `NO_SOUND` into
##   the generated `ux_defines.h` and links curses alone, instead of libao,
##   libsndfile, libvorbisfile, libmodplug and libsamplerate.
## * `CURSES_LDFLAGS=-lncursesw -ltinfow`: the catalog's ncurses keeps the
##   terminfo-level symbols in `libtinfow`. `CURSES` stays at upstream's
##   `ncursesw`, so the Makefile still adds `-D_XOPEN_SOURCE_EXTENDED` to
##   the curses flags.
## * `NO_PKGCONF=yes`: take those curses flags without asking pkg-config,
##   whatever the build host has installed.
## * `PREFIX=/usr`, `CC=gcc`, `AR=ar`, `RANLIB=ranlib`: the last two would
##   otherwise be looked up with `which`.
##
## `CFLAGS` is not passed on the command line: the Makefile appends to it,
## and its `-std=c99` is what keeps `typedef int bool` valid under GCC's
## C23 default. Frotz reads `/etc/frotz.conf` (`SYSCONFDIR`, upstream's
## default) and `~/.frotzrc`. It refuses to run as root.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/fr/frotz`) builds the same release with
## `PREFIX`, ncurses through `CURSES_CONFIG`, and `install-frotz`. Where it
## differs:
##
## * It always builds with sound, linking libao, libmodplug,
##   libsamplerate, libsndfile and libvorbis; this recipe builds without
##   (`SOUND_TYPE=none`), none of those libraries being in the catalog.
## * Its `frontend` argument (`"ncurses"` by default, or `"sdl"`) is not
##   mirrored: the recipe builds the curses front end, that argument's
##   default, and the SDL one would need SDL2 and its image, font and
##   mixer libraries. Its one patch fixes the SDL Makefile only.
## * It fetches GitLab's tag archive; see above for why this uses the IF
##   Archive tarball.
##
## Spack has no Frotz package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FrotzVersion* = "2.55"
  FrotzSourceUrl* =
    "https://www.ifarchive.org/if-archive/infocom/interpreters/frotz/frotz-2.55.tar.gz"
  FrotzSourceSha256* =
    "e3d6912ff94bca724759fe59aa222c1ee23aa4d35ffa15a0b40f72f97887d871"
  FrotzMakeVars* = [
    "PREFIX=/usr",
    "SOUND_TYPE=none",
    "CURSES_LDFLAGS=-lncursesw -ltinfow",
    "NO_PKGCONF=yes",
    "CC=gcc",
    "AR=ar",
    "RANLIB=ranlib",
  ]

package frotzSource:
  versions:
    "2.55":
      sourceRevision = FrotzVersion
      sourceUrl = FrotzSourceUrl
      sourceRepository = "https://gitlab.com/DavidGriffith/frotz"

  fetch:
    url: FrotzSourceUrl
    sha256: FrotzSourceSha256
    # The tarball wraps its tree in one `frotz-2.55/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # What upstream's `install_frotz` target runs.
    "mkdir"
    "install"

  buildDeps:
    # `<ncurses.h>` and the wide-character libraries.
    "ncurses >=6.0"

  config:
    discard

  executable frotz:
    discard

  build:
    setCurrentOwningPackageOverride("frotzSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # No configure step: these become `make` command-line variables.
        configureOptions = @FrotzMakeVars,
        skipConfigure = true,
      )
      discard pkg.executable("frotz")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
