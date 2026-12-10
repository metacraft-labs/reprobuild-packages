## `brogue-ce` from source: Brogue: Community Edition, the roguelike
## (BrogueCE/BrogueCE), with its terminal (ncurses) front end only.
##
## Brogue CE is the community-maintained continuation of Brian Walker's
## Brogue: a single-player dungeon crawl to the 26th depth for the Amulet
## of Yendor. It is C99 built by a plain Makefile with no configure step;
## `config.mk` holds the build switches.
##
## ## What the version pins
##
## 1.16, the latest release (tag `v1.16`, commit `66231522`). The project
## moved from `tmewett/BrogueCE` to `BrogueCE/BrogueCE`; the old location
## redirects.
##
## ## Where the digest comes from
##
## Upstream publishes no checksum file, and its 1.16 release carries no
## Linux build (earlier Linux builds are SDL-only), so no archive arm is
## pinned either. The source is fetched as a `git archive` of the release
## commit: GitHub's tag archives are not reachable from the sandbox this
## recipe was written in, while the repository itself is. The SHA-256 is of
## `git archive --format=tar 66231522a04d5fc71f91e338582e295b1c680ab7`,
## computed here (2026-12-10) with git 2.43 and 2.53, which agree; the
## same tree hashes to the NAR hash nixpkgs pins for its fetch of the tag.
## Not built (V2) in the cloud sandbox when this recipe was written; see
## the commit that adds it for its build status.
##
## ## How it is built
##
## `make` with `TERMINAL=YES GRAPHICS=NO RELEASE=YES`: the curses platform
## without SDL, and a release build, so the version string carries no
## `git describe` suffix and the build runs no git. `libs` replaces
## upstream's `-lm -lncurses` with `-lm -lncursesw -ltinfow`, because the
## catalog's ncurses is wide-character only and keeps the terminfo-level
## symbols in `libtinfow`; `CC=gcc` names the compiler. `CFLAGS` is not
## passed on the command line: the Makefile appends it to its own
## `-std=c99` and warning flags.
##
## Upstream has no install target. Brogue reads and writes its settings,
## saved games, recordings and high scores in the current directory, so the
## binary goes to `libexec/brogue-ce/` and `bin/brogue-ce` is upstream's
## `linux/brogue-multiuser.sh`, which changes into
## `${XDG_DATA_HOME:-~/.local/share}/Brogue` before it starts the game,
## with its `broguedir` pointed at that `libexec` directory relative to the
## script itself. The sample `keymap.txt` (read from the user directory if
## copied there) and the licence go to `share/doc/brogue-ce`.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/br/brogue-ce`) builds the same release with
## `TERMINAL`/`GRAPHICS` from its `terminal ? false` and `graphics ? true`
## arguments, and installs upstream's multi-user script as `bin/brogue-ce`
## with `broguedir` rewritten, as here. Where it differs:
##
## * Its default is the SDL build, with the terminal one off. This recipe
##   builds only the terminal front end, so neither argument is mirrored as
##   an option: the graphical build needs SDL2 and SDL2_image, which the
##   catalog does not carry.
## * It copies the whole `bin/` directory (the SDL build's fonts and tiles)
##   to `opt/brogue-ce`; the terminal build needs none of those assets.
##
## Spack has no Brogue package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BrogueCeVersion* = "1.16"
  BrogueCeRepository* = "https://github.com/BrogueCE/BrogueCE"
  BrogueCeGitUrl* = BrogueCeRepository & ".git"
  BrogueCeCommit* = "66231522a04d5fc71f91e338582e295b1c680ab7"
    ## Tag `v1.16`.
  BrogueCeArchiveSha256* =
    "1ef0638fc5032c046778b9e8cfe747d69cb9c2508a846c19cfc56f5b8df93077"
    ## git archive --format=tar <commit> | sha256sum
  BrogueCeMakeVars* = [
    "TERMINAL=YES",
    "GRAPHICS=NO",
    "RELEASE=YES",
    "CC=gcc",
    "libs=-lm -lncursesw -ltinfow",
  ]
  BrogueCeInstallCommand* = """root="$REPRO_AUTOTOOLS_INSTALL_ROOT/usr" && mkdir -p "$root/bin" "$root/libexec/brogue-ce" "$root/share/doc/brogue-ce" && cp build/bin/brogue "$root/libexec/brogue-ce/brogue" && chmod 0755 "$root/libexec/brogue-ce/brogue" && sed -e 's|^broguedir=.*$|broguedir="$(dirname -- "$(readlink -f -- "$0")")/../libexec/brogue-ce"|' build/linux/brogue-multiuser.sh > "$root/bin/brogue-ce" && grep -q '^broguedir="$(dirname' "$root/bin/brogue-ce" && chmod 0755 "$root/bin/brogue-ce" && cp build/bin/keymap.txt build/LICENSE.txt "$root/share/doc/brogue-ce/""""

package brogueCeSource:
  versions:
    "1.16":
      sourceRevision = "v" & BrogueCeVersion
      sourceUrl = BrogueCeGitUrl
      sourceRepository = BrogueCeRepository

  fetch:
    gitUrl: BrogueCeGitUrl
    gitRevision: BrogueCeCommit
    sha256: BrogueCeArchiveSha256
    # `git archive` has no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The Makefile records its variables under `vars/` with `cmp`.
    "cmp"
    # The install step.
    "mkdir"
    "cp"
    "chmod"
    "sed"
    "grep"

  buildDeps:
    # `<ncurses.h>` and the wide-character libraries.
    "ncurses >=6.0"

  config:
    discard

  executable `brogue-ce`:
    discard

  build:
    setCurrentOwningPackageOverride("brogueCeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # No configure step: these become `make` command-line variables.
        configureOptions = @BrogueCeMakeVars,
        skipConfigure = true,
        # Upstream has no install target; the binary is already built.
        installTarget = "bin/brogue",
        postInstallCommands = @[BrogueCeInstallCommand],
      )
      discard pkg.executable("brogue-ce")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
