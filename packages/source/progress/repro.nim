## progress built from its upstream tagged source.
##
## progress (formerly cv, the "Coreutils Viewer") finds running cp, mv, dd,
## tar, gzip and similar commands through `/proc` and shows how far each one
## has got through the files it has open, once or continuously with
## `--monitor`. The monitor view draws with ncurses.
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive. Its SHA-256 is the one Debian records for the
## unmodified `progress_0.17.orig.tar.gz` in `progress_0.17-1.dsc`, and the
## one Homebrew's formula pins for this archive URL; the bytes downloaded
## from Debian hash to it, and are byte-identical to
## `git archive --prefix=progress-0.17/ v0.17 | gzip -n` of the upstream tag.
##
## The project ships a plain Makefile and no configure step. On Linux it
## reads the `ncursesw` link flags through pkg-config, and refuses to build
## when pkg-config is missing (it checks with `which`) or does not know
## `ncursesw`; `install` places `progress`, `progress.1` and the zsh
## completion `_progress`. Nixpkgs (`pkgs/by-name/pr/progress`) builds it
## with `PREFIX` set, and with `pkg-config` and `which` for those checks.
## The catalog's ncurses installs no pkg-config files, so this recipe drops
## the two checks and has the Linux branch link with `NCURSES_LIBS`, set to
## `-lncursesw -ltinfow`: that ncurses keeps terminfo in `libtinfow`, and
## the procps and nano recipes link it the same way. That is the only
## change to upstream's tree. `uname` selects the Linux branch of the
## Makefile. Spack has no package for it.
##
## Build status: not built. The cloud sandbox could only take tools from
## PATH, which has no realization for the `ncurses` library dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ProgressVersion* = "0.17"
  ProgressSourceRevision* = "v" & ProgressVersion
  ProgressSourceRepository* = "https://github.com/Xfennec/progress"
  ProgressSourceUrl* =
    ProgressSourceRepository & "/archive/refs/tags/" &
      ProgressSourceRevision & ".tar.gz"
  ProgressSourceHash* =
    "ee9538fce98895dcf0d108087d3ee2e13f5c08ed94c983f0218a7a3d153b725d"
  ProgressMakeVars* = [
    "PREFIX=/usr",
    "NCURSES_LIBS=-lncursesw -ltinfow",
  ]
  ProgressSourcePatches* = [
    # Drop the Makefile's two pkg-config checks, and have its Linux branch
    # link with `NCURSES_LIBS` instead of `pkg-config ncursesw --libs`.
    "sed -i -e '/^ *ifeq (, $(shell /,/^ *endif$/d' " &
      "-e 's/$(shell $(PKG_CONFIG) ncursesw --libs)/$(NCURSES_LIBS)/' " &
      "./src/Makefile",
  ]
  ProgressNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "uname",
    "sed",
  ]
  ProgressBuildDeps* = [
    "ncurses >=6.0",
  ]

package progressSource:
  versions:
    "0.17":
      sourceRevision = ProgressSourceRevision
      sourceUrl = ProgressSourceUrl
      sourceRepository = ProgressSourceRepository

  fetch:
    url: ProgressSourceUrl
    sha256: ProgressSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `uname` selects the Makefile's Linux branch.
    "uname"
    ## Applies `ProgressSourcePatches`.
    "sed"

  buildDeps:
    ## The wide-character curses library the `--monitor` view draws with.
    "ncurses >=6.0"

  config:
    discard

  executable progress:
    ## Shows the progress of running coreutils-style copy commands.
    discard

  build:
    setCurrentOwningPackageOverride("progressSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @ProgressMakeVars,
        skipConfigure = true,
        srcPatches = @ProgressSourcePatches)
      discard pkg.executable("progress")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
