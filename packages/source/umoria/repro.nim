## `umoria` from source: Umoria, the 1980s dungeon crawl "The Dungeons of
## Moria" (dungeons-of-moria/umoria), in its modern C++ form.
##
## Umoria is the free release of Robert Koeneke's VMS Moria, ported to Unix
## in the 1980s and restored as C++14 since. It builds with CMake against
## ncurses. Its build has no install rules: it leaves the binary and its
## data files in `<build>/umoria/`, and the game opens `data/*.txt`,
## `LICENSE`, `scores.dat` and `game.sav` relative to the current
## directory.
##
## ## What the version pins
##
## 5.7.15, the latest release (tag `v5.7.15`, commit `624a051d`,
## 2021-06-02). The master branch has moved on without a newer release.
##
## ## Where the digest comes from
##
## Upstream publishes no source tarball and no checksum (its release
## downloads are Windows and macOS builds only, so no archive arm is
## pinned). The source is fetched as a `git archive` of the release commit,
## and the SHA-256 is of `git archive --format=tar
## 624a051dd368d19e86cc0c0908d658a7876809b3`, computed here (2026-12-10)
## with git 2.43 and 2.53, which agree. The tree matches Debian's
## `moria_5.7.15.orig.tar.gz` (GitHub's tag tarball, SHA-256
## `be5a93de...61e3` in Debian's signed `.dsc`) file for file, and hashes
## to the NAR hash nixpkgs pins for the tag. Not built (V2) in the cloud
## sandbox when this recipe was written; see the commit that adds it for
## its build status.
##
## ## How it is built
##
## `cmake_package` with `CMAKE_BUILD_TYPE=Release` (upstream's default)
## and `CURSES_NEED_WIDE=TRUE`, so CMake's FindCurses looks for
## `ncursesw` and `tinfow`, the only names the catalog's wide-character,
## split-terminfo ncurses installs. Before configuring, the recipe:
##
## * turns upstream's `-Werror` into `-Wno-error`, as nixpkgs does: the
##   tagged source warns under newer compilers;
## * drops `set(CMAKE_CXX_COMPILER g++)`, which pins whichever `g++` is
##   first on `PATH` ahead of the toolchain's (upstream commit `f294e58`
##   and Debian's `cross` patch do the same);
## * applies upstream commit `71dad41`, which corrects the bounds check on
##   the map data read from a saved game;
## * appends install rules: the binary to `libexec/umoria/`, the data
##   files and `LICENSE` to `share/umoria/`, and `bin/umoria`, a launcher
##   that changes into `~/.umoria`, links the data files there, creates an
##   empty `scores.dat` if there is none, and starts the game, which then
##   keeps its score file and `game.sav` in that directory.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/um/umoria`) builds the same release with
## ncurses 6 and these upstream commits: `71dad41` (applied here),
## `f294e58` (which also moves `project()` to the top; only its compiler
## change matters here), `bf513b05` (renames two anonymous structs for
## clang, which GCC does not need) and `d073e8f` (widens a buffer whose
## overflow upstream introduced after this release). Its wrapper runs the
## game from a temporary directory with the data linked in and
## `~/.umoria/scores.dat` and `~/.umoria/game.sav` passed through; the
## launcher here runs it from `~/.umoria` itself, so a save path given on
## the command line is relative to that directory. nixpkgs has no options
## for umoria.
##
## Spack has no Umoria package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  UmoriaVersion* = "5.7.15"
  UmoriaRepository* = "https://github.com/dungeons-of-moria/umoria"
  UmoriaGitUrl* = UmoriaRepository & ".git"
  UmoriaCommit* = "624a051dd368d19e86cc0c0908d658a7876809b3"
    ## Tag `v5.7.15`.
  UmoriaArchiveSha256* =
    "a46f68c114d376556f4bba305e33de5156d2a56d76c84364ede2ff2c69685ddc"
    ## git archive --format=tar <commit> | sha256sum
  UmoriaCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CURSES_NEED_WIDE=TRUE",
  ]
  UmoriaNoWerrorPatch* =
    """sed -i 's/ -Werror")$/ -Wno-error")/' src/CMakeLists.txt; grep -q ' -Wno-error")$' src/CMakeLists.txt"""
  UmoriaCompilerPatch* =
    """sed -i '/^set(CMAKE_CXX_COMPILER g++)$/d' src/CMakeLists.txt; if grep -q 'CMAKE_CXX_COMPILER g++' src/CMakeLists.txt; then echo 'CMakeLists.txt still pins g++' >&2; exit 1; fi"""
  UmoriaSaveBoundsPatch* =
    """sed -i 's/if (tile >= &dg.floor\[MAX_HEIGHT\]\[0\]) {/if (tile > \&dg.floor[MAX_HEIGHT-1][MAX_WIDTH-1]) {/' src/src/game_save.cpp; grep -q 'tile > &dg.floor\[MAX_HEIGHT-1\]\[MAX_WIDTH-1\]' src/src/game_save.cpp"""
  UmoriaLauncherPatch* =
    """printf '%s\n' '#!/bin/sh' '# Umoria opens its data files, score file and saved game relative to the' '# current directory, so run it from ~/.umoria.' 'set -e' 'prefix="$(dirname -- "$(readlink -f -- "$0")")/.."' 'mkdir -p "$HOME/.umoria"' 'cd "$HOME/.umoria"' 'ln -sfn "$prefix/share/umoria/data" data' 'ln -sfn "$prefix/share/umoria/LICENSE" LICENSE' '[ -e scores.dat ] || : > scores.dat' 'exec "$prefix/libexec/umoria/umoria" "$@"' > src/umoria.sh"""
  UmoriaInstallRulesPatch* =
    """printf '%s\n' '' '# Install rules (upstream has none): the game and its data under the' '# prefix, behind a launcher that runs it from ~/.umoria.' 'install(TARGETS umoria RUNTIME DESTINATION libexec/umoria)' 'install(DIRECTORY "${CMAKE_BINARY_DIR}/umoria/data" DESTINATION share/umoria)' 'install(FILES "${PROJECT_SOURCE_DIR}/LICENSE" DESTINATION share/umoria)' 'install(PROGRAMS "${PROJECT_SOURCE_DIR}/umoria.sh" DESTINATION bin RENAME umoria)' >> src/CMakeLists.txt"""
  # Applied in this order, each failing the build if its edit did not take;
  # the launcher is written before the install rule that names it.
  UmoriaSrcPatches* = [
    UmoriaNoWerrorPatch,
    UmoriaCompilerPatch,
    UmoriaSaveBoundsPatch,
    UmoriaLauncherPatch,
    UmoriaInstallRulesPatch,
  ]

package umoriaSource:
  versions:
    "5.7.15":
      sourceRevision = "v" & UmoriaVersion
      sourceUrl = UmoriaGitUrl
      sourceRepository = UmoriaRepository

  fetch:
    gitUrl: UmoriaGitUrl
    gitRevision: UmoriaCommit
    sha256: UmoriaArchiveSha256
    # `git archive` has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    # The source edits before configuring.
    "sed"
    "grep"

  buildDeps:
    # `<ncurses.h>` and the wide-character libraries.
    "ncurses >=6.0"

  config:
    discard

  executable umoria:
    discard

  build:
    setCurrentOwningPackageOverride("umoriaSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = "./build",
        generator = "Ninja",
        cacheVars = @UmoriaCacheVars,
        srcPatches = @UmoriaSrcPatches,
      )
      discard pkg.executable("umoria")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
