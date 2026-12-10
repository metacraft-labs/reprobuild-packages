## `nethack` from source: NetHack, the roguelike (nethack.org), with its tty
## window port only.
##
## NetHack is the single-player dungeon crawl for the Amulet of Yendor that
## grew out of Hack. It is C99, scripted in Lua, and built by Makefiles
## that `sys/unix/setup.sh` assembles from templates and a hints file; this
## recipe uses `sys/unix/hints/linux.500`.
##
## ## What the version pins
##
## 5.0.0, the latest release (tag `NetHack-5.0.0_Released`, 2026-05-02),
## the release line formerly called 3.7.
##
## ## Where the digest comes from
##
## nethack.org publishes the SHA-256 of the source tarball on its 5.0.0
## source download page (`https://www.nethack.org/v500/download-src.html`);
## the pin is that value, and the tarball downloaded here (2026-12-10)
## hashes to it. Upstream publishes no Linux binary, so no archive arm is
## pinned. Not built (V2) in the cloud sandbox when this recipe was
## written; see the commit that adds it for its build status.
##
## ## Lua
##
## NetHack's own build untars `lua-5.4.8.tar.gz` into `lib/` and links it
## statically; its Lua sandbox panics at startup on any Lua but 5.4.8 or
## 5.5.0. A recipe fetches one archive, so the Lua comes from the catalog's
## `lua` recipe instead, pinned at 5.4.8, the way distributions that
## package Lua separately build NetHack: the top Makefile no longer builds
## or copies a bundled `liblua.a`, the game links `-llua`, and
## `include/nhlua.h`, which the top Makefile generates from the bundled
## headers, is written up front for `<lua.h>`, with the same `NORETURN`
## declaration of `lua_error` and an `#error` should any Lua other than
## 5.4.8 be found. `liblua` is static, so the game needs no Lua at runtime.
##
## ## How it is built
##
## Before the build, the recipe edits the source tree:
##
## * `include/config.h`: `CHDIR` is removed, as in nixpkgs, so the game
##   plays in the directory it starts in rather than changing to its
##   read-only `HACKDIR`; `REPRODUCIBLE_BUILD` is turned on, so the build
##   date comes from `SOURCE_DATE_EPOCH` (2026-05-02T16:47:25Z, the newest
##   timestamp in the release tarball).
## * `sys/unix/sysconf`: `GDBPATH` and `GREPPATH` are commented out, as in
##   nixpkgs, so a crash does not run a debugger.
## * `sys/unix/hints/linux.500`: saves are compressed with `/usr/bin/gzip`
##   rather than `/bin/gzip`.
## * `sys/unix/Makefile.top`: `make` does not format the Guidebook, which
##   needs groff (the tarball's formatted `doc/Guidebook.txt` is installed
##   instead), and `egrep` is spelt `grep -E`.
## * `sys/unix/Makefile.src`: the `rm -f $(MAKEDEFS)` line goes, as in
##   nixpkgs, and the Lua changes above.
## * `sh sys/unix/setup.sh sys/unix/hints/linux.500` then writes the
##   Makefiles.
##
## `make` and `make install` run serially, as nixpkgs does, with
## `WANT_WIN_TTY=1 WANT_DEFAULT=tty` (the tty port only, upstream's
## default), `PREFIX=/usr`, `HACKDIR=/usr/lib/nethack`, and
## `CURSESLIB=-lncursesw -ltinfow` (the hints file asks pkg-config for
## `ncursesw`, which the catalog's ncurses does not describe, and otherwise
## falls back to `-ltinfo`). `NO_NHUUID=1`, empty `GIT_*` variables and
## `TESTGDBPATH=/nonexistent` keep the build host out of the result: no
## `ldconfig` probe for libuuid, no git, and `sysconf` written the same
## whether the host has gdb or not. The install has no `DESTDIR`, so its
## `INSTDIR`, `VARDIR` and `SHELLDIR` name the staging root, and
## `VARFILEPERM=0644` leaves `sysconf` readable by every player: the game
## reads it from `HACKDIR` (`/usr/lib/nethack/sysconf`) whoever runs it, and
## upstream's `0600` suits its single-user install, whose owner is the only
## player.
##
## The game, `recover`, `nhdat`, `sysconf` and the empty score files go to
## `lib/nethack`. `bin/nethack` replaces upstream's `nethack.sh`: it gives
## each user a playground in `${XDG_CONFIG_HOME:-~/.config}/nethack`, with
## their own score files and `save/` beside links to the shared data, and
## starts the game there. Crashed games are restored by the game itself
## (`SELF_RECOVER`). The Guidebook goes to `share/doc/nethack`, the
## `nethack` and `recover` man pages to `share/man/man6`.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/ne/nethack`) builds the same release with the
## hints file, `PREFIX`, serial make, the `CHDIR`, `sysconf` and
## `MAKEDEFS` edits above, and a launcher that runs the game from a
## per-user directory (`~/.config/nethack`). Where it differs:
##
## * It unpacks Lua 5.4.8 into the tree and links it as upstream does;
##   see "Lua" above for why this recipe takes it from the catalog.
## * It builds the curses port beside tty and makes curses the default
##   (`WANT_WIN_CURSES=1 WANT_DEFAULT=curses`); this recipe builds the tty
##   port only. Its `x11Mode` and `qtMode` arguments (both off) are not
##   mirrored: the X11 and Qt ports need libraries the catalog lacks.
## * Its launcher links the shared files and the user's files into a fresh
##   temporary directory per run and runs `recover` after a crash; the
##   launcher here runs the game in the user's directory, and the game
##   recovers its own crashed games.
## * It formats the Guidebook and man pages with groff; this recipe
##   installs the preformatted Guidebook and the man page sources.
##
## Spack has no NetHack package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NethackVersion* = "5.0.0"
  NethackSourceUrl* =
    "https://www.nethack.org/download/5.0.0/nethack-500-src.tgz"
  NethackSourceSha256* =
    "2959b7886aac76185b90aea0c9f80d14343f604de0ae96b3dd2a760f7ab3bde9"
  NethackSourceDateEpoch* = "1777740445"
    ## 2026-05-02T16:47:25Z, the newest file in the release tarball.
  NethackMakeVars* = [
    "WANT_WIN_TTY=1",
    "WANT_DEFAULT=tty",
    "PREFIX=/usr",
    "HACKDIR=/usr/lib/nethack",
    "CC=gcc",
    "CURSESLIB=-lncursesw -ltinfow",
    "NO_NHUUID=1",
    "GIT_HASH=",
    "GIT_BRANCH=",
    "GIT_PREFIX=",
    "TESTGDBPATH=/nonexistent",
  ]
  NethackInstallMakeVars* = [
    # The install has no DESTDIR; `make` expands the staging root that the
    # install step passes as `DESTDIR`.
    "INSTDIR=$(DESTDIR)/usr/lib/nethack",
    "VARDIR=$(DESTDIR)/usr/lib/nethack",
    "SHELLDIR=$(DESTDIR)/usr/bin",
    # Every player's game reads `/usr/lib/nethack/sysconf`.
    "VARFILEPERM=0644",
  ]
  NethackConfigPatch* =
    """sed -i -e '/define CHDIR/d' -e 's|^/\* #define REPRODUCIBLE_BUILD \*/|#define REPRODUCIBLE_BUILD|' src/include/config.h; grep -q '^#define REPRODUCIBLE_BUILD' src/include/config.h; if grep -q 'define CHDIR' src/include/config.h; then echo 'config.h still defines CHDIR' >&2; exit 1; fi"""
  NethackSysconfPatch* =
    """sed -i -E 's/^(GDBPATH|GREPPATH)/#\1/' src/sys/unix/sysconf; if grep -q -E '^(GDBPATH|GREPPATH)' src/sys/unix/sysconf; then echo 'sysconf still sets GDBPATH or GREPPATH' >&2; exit 1; fi"""
  NethackCompressPatch* =
    """sed -i 's|-DCOMPRESS=\\"/bin/gzip\\"|-DCOMPRESS=\\"/usr/bin/gzip\\"|' src/sys/unix/hints/linux.500; grep -q 'DCOMPRESS=\\"/usr/bin/gzip\\"' src/sys/unix/hints/linux.500"""
  NethackTopMakefilePatch* =
    """sed -i -e 's|^ALLDEP = $(PRECHECK) $(GAME) recover Guidebook |ALLDEP = $(PRECHECK) $(GAME) recover |' -e 's|if egrep -s librarian|if grep -E -s librarian|' -e 's|^include/nhlua.h: $(TOPLUALIB)$|include/nhlua.h:|' src/sys/unix/Makefile.top; if grep -q -E '^ALLDEP = .*Guidebook|egrep|^include/nhlua.h: .' src/sys/unix/Makefile.top; then echo 'Makefile.top still formats the Guidebook, runs egrep or builds the bundled Lua' >&2; exit 1; fi"""
  NethackSrcMakefilePatch* =
    """sed -i -e '/rm -f $(MAKEDEFS)/d' -e 's|^LUALIB = ../lib/lua/$(LUABASE)$|LUALIB =|' -e 's|^LUALIBS = $(LUALIB) -lm $(DLLIB)$|LUALIBS = -llua -lm $(DLLIB)|' src/sys/unix/Makefile.src; grep -q '^LUALIBS = -llua -lm' src/sys/unix/Makefile.src; grep -q '^LUALIB =$' src/sys/unix/Makefile.src"""
  NethackLuaHeaderPatch* =
    """printf '%s\n' '/* nhlua.h - for the external Lua 5.4.8, in place of the one the top Makefile writes */' '#include <lua.h>' '#if LUA_VERSION_RELEASE_NUM != 50408' '#error "NetHack 5.0.0 runs its Lua sandbox on Lua 5.4.8 only"' '#endif' 'ATTRNORETURN LUA_API int   (lua_error) (lua_State *L) NORETURN;' '#include <lualib.h>' '#include <lauxlib.h>' '/*nhlua.h*/' > src/include/nhlua.h"""
  NethackSetupCommand* =
    "(cd src && sh sys/unix/setup.sh sys/unix/hints/linux.500)"
  NethackInstallCommand* = """root="$REPRO_AUTOTOOLS_INSTALL_ROOT/usr" && test -x "$root/lib/nethack/nethack" && test -f "$root/lib/nethack/nhdat" && rm -f "$root/bin/nethack" && printf '%s\n' '#!/bin/sh' '# NetHack keeps its scores, lock files and saved games in its playground,' '# the directory it runs in. Give each user one, holding links to the' '# shared game data, and start the game there.' 'set -e' 'hackdir="$(dirname -- "$(readlink -f -- "$0")")/../lib/nethack"' 'playground="${XDG_CONFIG_HOME:-$HOME/.config}/nethack"' 'mkdir -p "$playground/save"' 'cd "$playground"' 'for f in perm record logfile xlogfile livelog; do [ -e "$f" ] || : > "$f"; done' 'for f in "$hackdir"/*; do' '  case "${f##*/}" in' '    perm|record|logfile|xlogfile|livelog|save) ;;' '    *) ln -sfn "$f" "${f##*/}" ;;' '  esac' 'done' 'exec "$hackdir/nethack" "$@"' > "$root/bin/nethack" && chmod 0755 "$root/bin/nethack" && mkdir -p "$root/share/doc/nethack" "$root/share/man/man6" && cp build/doc/Guidebook.txt build/dat/license "$root/share/doc/nethack/" && cp build/doc/nethack.6 build/doc/recover.6 "$root/share/man/man6/""""

package nethackSource:
  versions:
    "5.0.0":
      sourceRevision = "NetHack-5.0.0_Released"
      sourceUrl = NethackSourceUrl
      sourceRepository = "https://github.com/NetHack/NetHack"

  fetch:
    url: NethackSourceUrl
    sha256: NethackSourceSha256
    # The tarball wraps its tree in one `NetHack-5.0.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The source edits, `setup.sh` and the Makefiles' own text processing.
    "sed"
    "awk"
    "grep"
    "sort"
    "diff"
    # The install step.
    "mkdir"
    "cp"
    "chmod"

  buildDeps:
    # The tty port's terminfo calls.
    "ncurses >=6.0"
    # NetHack's level and quest scripts run in an embedded Lua 5.4.8,
    # linked statically.
    "lua >=5.4.8 <5.4.9"

  config:
    discard

  executable nethack:
    discard

  build:
    setCurrentOwningPackageOverride("nethackSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # No configure step: these become `make` command-line variables.
        configureOptions = @NethackMakeVars,
        installMakeVars = @NethackInstallMakeVars,
        skipConfigure = true,
        # Upstream's Makefiles are not safe for parallel make.
        makeJobs = 1,
        srcPatches = @[
          NethackConfigPatch,
          NethackSysconfPatch,
          NethackCompressPatch,
          NethackTopMakefilePatch,
          NethackSrcMakefilePatch,
          NethackLuaHeaderPatch,
          NethackSetupCommand,
        ],
        postInstallCommands = @[NethackInstallCommand],
        extraEnv = @[("SOURCE_DATE_EPOCH", NethackSourceDateEpoch)],
      )
      discard pkg.executable("nethack")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    # Saved games are compressed with /usr/bin/gzip.
    "gzip"
