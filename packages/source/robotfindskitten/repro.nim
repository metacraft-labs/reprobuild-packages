## robotfindskitten built from its upstream release.
##
## robotfindskitten is a zen simulation: as robot, find kitten among the
## non-kitten items on the screen.
##
## The fetch pins the 3.0000000.726 release asset from the project's
## Codeberg repository, where upstream moved after 2.8284271.702. Upstream
## publishes no checksum for it, so the SHA-256 is computed over the bytes
## downloaded from that URL. Build status: not built.
##
## The tarball ships a generated `configure`, whose only library probe is
## `-lncurses`. The catalog's ncurses is the wide-character build with a
## separate terminfo library and installs no `libncurses.so`, so the source
## patch points that probe at `-lncursesw` and `LIBS=-ltinfow` supplies the
## terminfo library the probe and the link need.
##
## `execgamesdir=/usr/bin` installs the program on PATH instead of upstream's
## `$(prefix)/games`, as Nixpkgs does. The non-kitten items are installed in
## `/usr/share/games/robotfindskitten`, which the program reads at run time.
## The game keeps no score file. `INFO_DEPS=` keeps make from building or
## installing the Texinfo manual, so the build needs no `makeinfo` (texinfo
## is not in the catalog yet); the man page is still installed.
##
## Nixpkgs (`pkgs/by-name/ro/robotfindskitten`) still builds 2.8284271.702
## from the GitHub tag, reruns autoreconf and builds the info manual with
## texinfo. This recipe uses the newer release's generated `configure`
## instead, so it needs neither autotools nor texinfo. Neither Nixpkgs nor
## Spack exposes build options for this package, so `config:` is empty.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RobotfindskittenVersion* = "3.0000000.726"
  RobotfindskittenSourceRepository* =
    "https://codeberg.org/robotfindskitten/robotfindskitten"
  RobotfindskittenSourceUrl* =
    RobotfindskittenSourceRepository & "/releases/download/" &
      RobotfindskittenVersion & "/robotfindskitten-" &
      RobotfindskittenVersion & ".tar.gz"
  RobotfindskittenSourceHash* =
    "290172b0a04c9a80400bc3b668eb844e24b03a377e2a6b349218b56f7106a1b7"
  RobotfindskittenConfigureOptions* = [
    "LIBS=-ltinfow",
  ]
  RobotfindskittenMakeVars* = [
    "INFO_DEPS=",
    "execgamesdir=/usr/bin",
  ]
  RobotfindskittenSourcePatches* = [
    # Probe for, and link, the wide-character ncurses library.
    "sed -i 's/-lncurses\\b/-lncursesw/g' ./src/configure",
  ]
  RobotfindskittenNativeBuildDeps* = [
    "awk",
    "diff",
    "make",
    "gcc >=11",
    "sed",
  ]
  RobotfindskittenBuildDeps* = [
    "ncurses >=6.0",
  ]

package robotfindskittenSource:
  versions:
    "3.0000000.726":
      sourceRevision = RobotfindskittenVersion
      sourceUrl = RobotfindskittenSourceUrl
      sourceRepository = RobotfindskittenSourceRepository

  fetch:
    url: RobotfindskittenSourceUrl
    sha256: RobotfindskittenSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "make"
    "gcc >=11"
    ## The source patch edits `configure` with sed.
    "sed"

  buildDeps:
    "ncurses >=6.0"

  config:
    discard

  executable robotfindskitten:
    discard

  build:
    setCurrentOwningPackageOverride("robotfindskittenSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @RobotfindskittenConfigureOptions,
        makeVars = @RobotfindskittenMakeVars,
        srcPatches = @RobotfindskittenSourcePatches)
      discard pkg.executable("robotfindskitten")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
