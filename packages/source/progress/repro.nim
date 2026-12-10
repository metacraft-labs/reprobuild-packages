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
## reads the `ncursesw` link flags through pkg-config and refuses to build
## when pkg-config is missing, which it checks with `which`; `install`
## places `progress`, `progress.1` and the zsh completion `_progress`.
## Nixpkgs (`pkgs/by-name/pr/progress`) builds it with only `PREFIX` set
## and adds `which` for that check. The catalog has no `which`, so the
## recipe has the check ask the shell (`command -v`) instead, the only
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
  ]
  ProgressSourcePatches* = [
    # The Makefile's pkg-config presence check, without `which`.
    "sed -i 's/which $(PKG_CONFIG)/command -v $(PKG_CONFIG)/' ./src/Makefile",
  ]
  ProgressNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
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
    ## The Makefile reads `pkg-config ncursesw --libs`.
    "pkg-config"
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
