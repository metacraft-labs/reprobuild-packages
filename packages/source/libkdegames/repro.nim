## libkdegames -- the library that KDE games share (`KDEGames6`): card decks,
## themes, highscores, sound and the game views. Built from its KDE Gear
## 26.12.0 release tarball.
##
## Digest: the SHA-256 that download.kde.org publishes beside the tarball
## (`libkdegames-26.12.0.tar.xz.sha256`), checked against the downloaded
## bytes. It matches the hash Nixpkgs pins.
## Not built: it needs the Qt 6 and KDE Frameworks closure, which was not
## built in the cloud sandbox.
##
## Version. 26.12.0 is the latest KDE Gear release. Its CMakeLists asks for
## Qt 6.5 and KDE Frameworks 6.0 or later, and its sources compile against
## Qt 6.8.3 and KDE Frameworks 6.8.0 with the options below (checked outside
## Reprobuild, with the nixos-24.11 packages), so the catalog's Qt 6.8.1 and
## Frameworks 6.10.0 are expected to build it.
##
## Sound. The backend is OpenAL with libsndfile, both required. There is no
## switch for another backend. `openal-soft` is the catalog identity for
## OpenAL.
##
## SVGZ. Card decks and themes are installed as SVGZ. 7-Zip compresses them
## when CMake finds `7zz`, and `gzip -9 -n` does otherwise; svgcleaner
## shrinks them when it is found. Neither 7-Zip nor svgcleaner is in the
## catalog, so both lookups are switched off and gzip always compresses,
## whatever the build machine has. Nixpkgs uses 7-Zip and svgcleaner.
##
## Prior art: Nixpkgs (`pkgs/kde/gear/libkdegames`) adds 7-Zip, svgcleaner,
## OpenAL, libsndfile, Qt Declarative and Qt SVG to the common KDE inputs.
## It sets no options of its own and applies no patches. Spack has no KDE
## Gear packages. `BUILD_TESTING=OFF` and the Release build type are what the
## Nixpkgs CMake hook passes. `HIGHSCORE_DIRECTORY` stays empty (per-user
## highscores), as upstream and Nixpkgs leave it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibkdegamesVersion* = "26.12.0"
  LibkdegamesSourceUrl* =
    "https://download.kde.org/stable/release-service/26.12.0/src/" &
    "libkdegames-26.12.0.tar.xz"
  LibkdegamesSourceHash* =
    "2fefe7ff28c42e7fe0a68053c3a997d659e89c668e086e928a0cec6db8f707a6"
  LibkdegamesSourceRepository* = "https://invent.kde.org/games/libkdegames"
  LibkdegamesNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "gzip",
  ]
  LibkdegamesBuildDeps* = [
    "extra-cmake-modules >=6.0",
    "qt6-base >=6.5",
    "qt6-declarative >=6.5",
    "qt6-svg >=6.5",
    "karchive >=6.0",
    "kcolorscheme >=6.0",
    "kcompletion >=6.0",
    "kconfig >=6.0",
    "kconfigwidgets >=6.0",
    "kdnssd >=6.0",
    "kguiaddons >=6.0",
    "kiconthemes >=6.0",
    "ki18n >=6.0",
    "knewstuff >=6.0",
    "kxmlgui >=6.0",
    "openal-soft",
    "libsndfile >=1.0.21",
  ]
  LibkdegamesRuntimeDeps* = [
    "qt6-base >=6.5",
    "qt6-declarative >=6.5",
    "qt6-svg >=6.5",
    "openal-soft",
    "libsndfile >=1.0.21",
  ]
  LibkdegamesCmakeOptions* = [
    "BUILD_TESTING=OFF",
    "CMAKE_BUILD_TYPE=Release",
    # gzip compresses the SVGZ files on every host (see the header).
    "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_svgcleaner=ON",
  ]

package libkdegamesSource:
  versions:
    "26.12.0":
      sourceRevision = "v" & LibkdegamesVersion
      sourceUrl = LibkdegamesSourceUrl
      sourceRepository = LibkdegamesSourceRepository

  fetch:
    url: LibkdegamesSourceUrl
    sha256: LibkdegamesSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## Compresses the card decks and themes to SVGZ.
    "gzip"

  buildDeps:
    ## `find_package(ECM 6.0.0)`.
    "extra-cmake-modules >=6.0"
    ## Qt6 Widgets, Test and Network; Qml and Quick; Svg.
    "qt6-base >=6.5"
    "qt6-declarative >=6.5"
    "qt6-svg >=6.5"
    ## `find_package(KF6 6.0.0 REQUIRED COMPONENTS ...)`.
    "karchive >=6.0"
    "kcolorscheme >=6.0"
    "kcompletion >=6.0"
    "kconfig >=6.0"
    "kconfigwidgets >=6.0"
    "kdnssd >=6.0"
    "kguiaddons >=6.0"
    "kiconthemes >=6.0"
    "ki18n >=6.0"
    "knewstuff >=6.0"
    "kxmlgui >=6.0"
    ## The sound backend: OpenAL plays, libsndfile decodes. CMake checks
    ## that libsndfile is 1.0.21 or later.
    "openal-soft"
    "libsndfile >=1.0.21"

  config:
    discard

  library libKDEGames6:
    ## `libKDEGames6.so.6`, its headers and the `KDEGames6` CMake package
    ## that the games look up.
    discard

  library libKDEGames6Private:
    ## `libKDEGames6Private.so.6`: the KGame network-game framework (the
    ## KDNSSD user), the chat widgets and `KGameSvgDocument`, linked by
    ## other KDE games.
    discard

  build:
    setCurrentOwningPackageOverride("libkdegamesSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @LibkdegamesCmakeOptions)
      discard pkg.library("libKDEGames6")
      discard pkg.library("libKDEGames6Private")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.5"
    "qt6-declarative >=6.5"
    "qt6-svg >=6.5"
    "openal-soft"
    "libsndfile >=1.0.21"
