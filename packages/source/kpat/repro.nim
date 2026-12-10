## kpat -- KPatience, KDE's solitaire card games, built from its KDE Gear
## 26.12.0 release tarball.
##
## Digest: the SHA-256 that download.kde.org publishes beside the tarball
## (`kpat-26.12.0.tar.xz.sha256`), checked against the downloaded bytes. It
## matches the hash Nixpkgs pins.
## Not built: it needs the Qt 6 and KDE Frameworks closure, which was not
## built in the cloud sandbox.
##
## Version. 26.12.0 is the latest KDE Gear release. Its CMakeLists asks for
## Qt 6.5 and KDE Frameworks 6.0 or later, and its sources compile against
## Qt 6.8.3 and KDE Frameworks 6.8.0 with the options below (checked outside
## Reprobuild, with the nixos-24.11 packages; `kpat --version` then answers
## `kpat 26.12.0`), so the catalog's Qt 6.8.1 and Frameworks 6.10.0 are
## expected to build it. `libkdegames` comes from the same Gear release.
##
## Solvers. KPatience links `libfreecell-solver` (required) and
## `libblack_hole_solver` (`WITH_BH_SOLVER`, on by default) and finds both
## through pkg-config.
##
## Sound. The card sounds are Ogg Vorbis files, played through the OpenAL
## and libsndfile backend of `libkdegames`. The catalog's libsndfile is built
## without its external codecs (`ENABLE_EXTERNAL_LIBS=OFF`), so they stay
## silent until it is built with them.
##
## Options:
## - `BUILD_DOC=OFF`: the handbook needs KDocTools, which is not in the
##   catalog.
## - The 7-Zip lookup is switched off, so `gzip -9 -n` always compresses
##   the SVGZ themes. Nixpkgs uses 7-Zip.
##
## Prior art: Nixpkgs (`pkgs/kde/gear/kpat`) adds 7-Zip, shared-mime-info,
## Qt SVG and both solvers to the common KDE inputs, and puts
## libkdegames' data directory, which holds the card decks, on
## `XDG_DATA_DIRS` in its wrapper. It sets no options of its own (so it
## builds the handbook) and applies no patches. Spack has no KDE Gear
## packages.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KpatVersion* = "26.12.0"
  KpatSourceUrl* =
    "https://download.kde.org/stable/release-service/26.12.0/src/" &
    "kpat-26.12.0.tar.xz"
  KpatSourceHash* =
    "e19a9fa2e8ddb35b3277725bfaba6c6f4b025f4f6917e3180ece8cc892ce2476"
  KpatSourceRepository* = "https://invent.kde.org/games/kpat"
  KpatNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "gzip",
    "pkg-config",
    "shared-mime-info",
  ]
  KpatBuildDeps* = [
    "extra-cmake-modules >=6.0",
    "qt6-base >=6.5",
    "qt6-declarative >=6.5",
    "qt6-svg >=6.5",
    "kcompletion >=6.0",
    "kconfig >=6.0",
    "kconfigwidgets >=6.0",
    "kcoreaddons >=6.0",
    "kcrash >=6.0",
    "kdbusaddons >=6.0",
    "kguiaddons >=6.0",
    "ki18n >=6.0",
    "kio >=6.0",
    "knewstuff >=6.0",
    "kwidgetsaddons >=6.0",
    "kxmlgui >=6.0",
    "libkdegames >=26.12",
    "freecell-solver >=6.0",
    "black-hole-solver >=1.0",
  ]
  KpatRuntimeDeps* = [
    "qt6-base >=6.5",
    "qt6-svg >=6.5",
    "libkdegames >=26.12",
    "freecell-solver >=6.0",
    "black-hole-solver >=1.0",
  ]
  KpatCmakeOptions* = [
    "BUILD_TESTING=OFF",
    "BUILD_DOC=OFF",
    "WITH_BH_SOLVER=ON",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON",
  ]

package kpatSource:
  versions:
    "26.12.0":
      sourceRevision = "v" & KpatVersion
      sourceUrl = KpatSourceUrl
      sourceRepository = KpatSourceRepository

  fetch:
    url: KpatSourceUrl
    sha256: KpatSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## Compresses the themes to SVGZ.
    "gzip"
    ## Finds `libfreecell-solver` and `libblack-hole-solver`.
    "pkg-config"
    ## `find_package(SharedMimeInfo REQUIRED)` for the saved-game MIME type.
    "shared-mime-info"

  buildDeps:
    ## `find_package(ECM 6.0.0)`.
    "extra-cmake-modules >=6.0"
    ## Qt6 Widgets, Test and Xml; Qml (through the `KDEGames6` package);
    ## Svg.
    "qt6-base >=6.5"
    "qt6-declarative >=6.5"
    "qt6-svg >=6.5"
    ## `find_package(KF6 6.0.0 REQUIRED COMPONENTS ...)`.
    "kcompletion >=6.0"
    "kconfig >=6.0"
    "kconfigwidgets >=6.0"
    "kcoreaddons >=6.0"
    "kcrash >=6.0"
    "kdbusaddons >=6.0"
    "kguiaddons >=6.0"
    "ki18n >=6.0"
    "kio >=6.0"
    "knewstuff >=6.0"
    "kwidgetsaddons >=6.0"
    "kxmlgui >=6.0"
    ## `find_package(KDEGames6 6.0.0 REQUIRED)`, from the same Gear release.
    "libkdegames >=26.12"
    "freecell-solver >=6.0"
    "black-hole-solver >=1.0"

  config:
    discard

  executable kpat:
    discard

  build:
    setCurrentOwningPackageOverride("kpatSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @KpatCmakeOptions)
      discard pkg.executable("kpat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.5"
    "qt6-svg >=6.5"
    "libkdegames >=26.12"
    "freecell-solver >=6.0"
    "black-hole-solver >=1.0"
