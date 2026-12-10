## kmines -- KMines, KDE's Minesweeper game, built from its KDE Gear 26.12.0
## release tarball.
##
## Digest: the SHA-256 that download.kde.org publishes beside the tarball
## (`kmines-26.12.0.tar.xz.sha256`), checked against the downloaded bytes.
## It matches the hash Nixpkgs pins.
## Not built: it needs the Qt 6 and KDE Frameworks closure, which was not
## built in the cloud sandbox.
##
## Version. 26.12.0 is the latest KDE Gear release. Its CMakeLists asks for
## Qt 6.5 and KDE Frameworks 6.0 or later, and its sources compile against
## Qt 6.8.3 and KDE Frameworks 6.8.0 with the options below (checked outside
## Reprobuild, with the nixos-24.11 packages; `kmines --version` then answers
## `kmines 4.0.26120`), so the catalog's Qt 6.8.1 and Frameworks 6.10.0 are
## expected to build it. `libkdegames` comes from the same Gear release.
##
## Options. KDocTools, which builds the handbook, is optional upstream and
## not in the catalog, so its lookup is switched off. The 7-Zip lookup is
## switched off too, so `gzip -9 -n` always compresses the SVGZ themes.
## Nixpkgs uses 7-Zip.
##
## Prior art: Nixpkgs (`pkgs/kde/gear/kmines`) adds 7-Zip to the common KDE
## inputs, sets no options of its own and applies no patches. Spack has no
## KDE Gear packages.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KminesVersion* = "26.12.0"
  KminesSourceUrl* =
    "https://download.kde.org/stable/release-service/26.12.0/src/" &
    "kmines-26.12.0.tar.xz"
  KminesSourceHash* =
    "4fe6e8e5a047b1cbf08562fb3e4004ea24d7645262f4c8e39b0a83912f2fdf33"
  KminesSourceRepository* = "https://invent.kde.org/games/kmines"
  KminesNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "gzip",
  ]
  KminesBuildDeps* = [
    "extra-cmake-modules >=6.0",
    "qt6-base >=6.5",
    "qt6-declarative >=6.5",
    "kcompletion >=6.0",
    "kconfig >=6.0",
    "kconfigwidgets >=6.0",
    "kcoreaddons >=6.0",
    "kcrash >=6.0",
    "kdbusaddons >=6.0",
    "ki18n >=6.0",
    "kiconthemes >=6.0",
    "ktextwidgets >=6.0",
    "kwidgetsaddons >=6.0",
    "kxmlgui >=6.0",
    "libkdegames >=26.12",
  ]
  KminesRuntimeDeps* = [
    "qt6-base >=6.5",
    "libkdegames >=26.12",
  ]
  KminesCmakeOptions* = [
    "BUILD_TESTING=OFF",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_DISABLE_FIND_PACKAGE_KF6DocTools=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON",
  ]

package kminesSource:
  versions:
    "26.12.0":
      sourceRevision = "v" & KminesVersion
      sourceUrl = KminesSourceUrl
      sourceRepository = KminesSourceRepository

  fetch:
    url: KminesSourceUrl
    sha256: KminesSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## Compresses the themes to SVGZ.
    "gzip"

  buildDeps:
    ## `find_package(ECM 6.0.0)`.
    "extra-cmake-modules >=6.0"
    ## Qt6 Widgets; Qml through the `KDEGames6` package.
    "qt6-base >=6.5"
    "qt6-declarative >=6.5"
    ## `find_package(KF6 6.0.0 REQUIRED COMPONENTS ...)`, plus KCompletion
    ## through the `KDEGames6` package.
    "kcompletion >=6.0"
    "kconfig >=6.0"
    "kconfigwidgets >=6.0"
    "kcoreaddons >=6.0"
    "kcrash >=6.0"
    "kdbusaddons >=6.0"
    "ki18n >=6.0"
    "kiconthemes >=6.0"
    "ktextwidgets >=6.0"
    "kwidgetsaddons >=6.0"
    "kxmlgui >=6.0"
    ## `find_package(KDEGames6 6.0.0 REQUIRED)`, from the same Gear release.
    "libkdegames >=26.12"

  config:
    discard

  executable kmines:
    discard

  build:
    setCurrentOwningPackageOverride("kminesSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @KminesCmakeOptions)
      discard pkg.executable("kmines")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.5"
    "libkdegames >=26.12"
