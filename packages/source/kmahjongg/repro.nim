## kmahjongg -- KMahjongg, KDE's Mahjong solitaire game, built from its KDE
## Gear 26.12.0 release tarball.
##
## Digest: the SHA-256 that download.kde.org publishes beside the tarball
## (`kmahjongg-26.12.0.tar.xz.sha256`), checked against the downloaded bytes.
## It matches the hash Nixpkgs pins.
## Not built: it needs the Qt 6 and KDE Frameworks closure, which was not
## built in the cloud sandbox.
##
## Version. 26.12.0 is the latest KDE Gear release. Its CMakeLists asks for
## Qt 6.5 and KDE Frameworks 6.0 or later, and its sources compile against
## Qt 6.8.3 and KDE Frameworks 6.8.0 with the options below (checked outside
## Reprobuild, with the nixos-24.11 packages; `kmahjongg --version` then
## answers `kmahjongg 0.9.26120`), so the catalog's Qt 6.8.1 and Frameworks
## 6.10.0 are expected to build it. `libkmahjongg` and `libkdegames` come
## from the same Gear release. The tile sets and layouts it shows are
## installed by `libkmahjongg`.
##
## Options. `BUILD_DOC=OFF`: the handbook needs KDocTools, which is not in
## the catalog. The application icon ships pre-compressed, so no SVGZ
## compressor is needed.
##
## Prior art: Nixpkgs (`pkgs/kde/gear/kmahjongg`) adds Qt Declarative and
## Qt SVG to the common KDE inputs and puts libkmahjongg's data directory on
## `XDG_DATA_DIRS` in its wrapper. It sets no options of its own (so it
## builds the handbook) and applies no patches. Spack has no KDE Gear
## packages.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KmahjonggVersion* = "26.12.0"
  KmahjonggSourceUrl* =
    "https://download.kde.org/stable/release-service/26.12.0/src/" &
    "kmahjongg-26.12.0.tar.xz"
  KmahjonggSourceHash* =
    "e4d0cb1cfd684bac36cdbf1b09d594ea09bd3c5846129a07ec50c5c72d245b8e"
  KmahjonggSourceRepository* = "https://invent.kde.org/games/kmahjongg"
  KmahjonggNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
  ]
  KmahjonggBuildDeps* = [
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
    "ki18n >=6.0",
    "knewstuff >=6.0",
    "kxmlgui >=6.0",
    "libkmahjongg >=26.12",
    "libkdegames >=26.12",
  ]
  KmahjonggRuntimeDeps* = [
    "qt6-base >=6.5",
    "qt6-svg >=6.5",
    "libkmahjongg >=26.12",
    "libkdegames >=26.12",
  ]
  KmahjonggCmakeOptions* = [
    "BUILD_TESTING=OFF",
    "BUILD_DOC=OFF",
    "CMAKE_BUILD_TYPE=Release",
  ]

package kmahjonggSource:
  versions:
    "26.12.0":
      sourceRevision = "v" & KmahjonggVersion
      sourceUrl = KmahjonggSourceUrl
      sourceRepository = KmahjonggSourceRepository

  fetch:
    url: KmahjonggSourceUrl
    sha256: KmahjonggSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    ## `find_package(ECM 6.0.0)`.
    "extra-cmake-modules >=6.0"
    ## Qt6 Core and Gui; Qml through the `KDEGames6` package; Svg.
    "qt6-base >=6.5"
    "qt6-declarative >=6.5"
    "qt6-svg >=6.5"
    ## `find_package(KF6 6.0.0 REQUIRED COMPONENTS ...)`, plus KCompletion
    ## and KConfigWidgets through the `KDEGames6` package.
    "kcompletion >=6.0"
    "kconfig >=6.0"
    "kconfigwidgets >=6.0"
    "kcoreaddons >=6.0"
    "kcrash >=6.0"
    "kdbusaddons >=6.0"
    "ki18n >=6.0"
    "knewstuff >=6.0"
    "kxmlgui >=6.0"
    ## `KMahjongglib6` and `KDEGames6`, from the same Gear release.
    "libkmahjongg >=26.12"
    "libkdegames >=26.12"

  config:
    discard

  executable kmahjongg:
    discard

  build:
    setCurrentOwningPackageOverride("kmahjonggSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @KmahjonggCmakeOptions)
      discard pkg.executable("kmahjongg")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.5"
    "qt6-svg >=6.5"
    "libkmahjongg >=26.12"
    "libkdegames >=26.12"
