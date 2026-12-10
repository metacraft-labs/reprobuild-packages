## Moon-Buggy built from its upstream release.
##
## Moon-Buggy is a curses game: drive a buggy across the moon's surface,
## jump the craters and shoot the rocks in its way.
##
## The fetch pins the 1.1.0 release tarball. Its SHA-256 is computed over
## the bytes downloaded from the upstream URL; those bytes match the SHA-1
## upstream publishes on its download page
## (3d7f1055c33f305c9887a0ea77ffcdb87a2df885) and the digest Nixpkgs pins.
## Build status: not built.
##
## The tarball ships a generated `configure`. The catalog's ncurses is the
## wide-character build with a separate terminfo library, so the recipe
## names `-lncursesw` and `-ltinfow` instead of letting configure probe for
## `-lcurses` or `-lncurses`, which that build does not install.
##
## Scores. Upstream's install creates a shared score directory under
## `$(sharedstatedir)` and runs the freshly installed game once to create
## the score file there. That would leave a score file inside the read-only
## package output, and the game exits when it cannot open an existing score
## file for writing. The recipe instead sets the shared location to
## `/var/games/moon-buggy`, which the package does not create, and drops
## both install steps from `Makefile.in` (Debian drops the same hook). The
## game then keeps each user's scores in `~/.mbscore`, its built-in
## per-user fallback; an administrator can still create a writable
## `/var/games/moon-buggy` for a shared table.
##
## Info manual. `INFO_DEPS=` keeps make from building or installing the
## Texinfo manual, so the build needs no `makeinfo` (texinfo is not in the
## catalog yet). The man page is still installed.
##
## Nixpkgs (`pkgs/by-name/mo/moon-buggy`) builds the same tarball with
## default flags. The recipe differs only in the curses library names and
## the score-file handling above. Neither Nixpkgs nor Spack exposes build
## options for this package, so `config:` is empty.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MoonBuggyVersion* = "1.1.0"
  MoonBuggySourceUrl* =
    "https://www.seehuhn.de/programs/moon-buggy/moon-buggy-" &
      MoonBuggyVersion & ".tar.gz"
  MoonBuggySourceHash* =
    "259ae6e7b1838c40532af5c0f20cd7c6173cd5c552ede408114064475bcfc5b6"
  MoonBuggySourceRepository* = "https://www.seehuhn.de/pages/moon-buggy"
  MoonBuggyConfigureOptions* = [
    "--sharedstatedir=/var/games",
    "--with-curses-libs=-lncursesw",
    "LIBS=-ltinfow",
  ]
  MoonBuggyMakeVars* = [
    "INFO_DEPS=",
  ]
  MoonBuggySourcePatches* = [
    # Drop the score-directory creation and the post-install run of the
    # game that writes the shared score file.
    "sed -i -e '/mkinstalldirs.*scoredir/d' " &
      "-e '/moon-buggy -c$/d' ./src/Makefile.in",
  ]
  MoonBuggyNativeBuildDeps* = [
    "awk",
    "diff",
    "make",
    "gcc >=11",
    "sed",
  ]
  MoonBuggyBuildDeps* = [
    "ncurses >=6.0",
  ]

package moonBuggySource:
  versions:
    "1.1.0":
      sourceRevision = MoonBuggyVersion
      sourceUrl = MoonBuggySourceUrl
      sourceRepository = MoonBuggySourceRepository

  fetch:
    url: MoonBuggySourceUrl
    sha256: MoonBuggySourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "make"
    "gcc >=11"
    ## The source patch and the man-page rule in `Makefile.in` use sed.
    "sed"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable `moon-buggy`:
    discard

  build:
    setCurrentOwningPackageOverride("moonBuggySource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @MoonBuggyConfigureOptions,
        makeVars = @MoonBuggyMakeVars,
        srcPatches = @MoonBuggySourcePatches)
      discard pkg.executable("moon-buggy")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
