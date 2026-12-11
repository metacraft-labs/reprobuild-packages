## libkmahjongg -- the tile sets, backgrounds and rendering code of KDE's
## Mahjong games (`KMahjongglib6`), built from its KDE Gear 26.12.0 release
## tarball.
##
## Digest: the SHA-256 that download.kde.org publishes beside the tarball
## (`libkmahjongg-26.12.0.tar.xz.sha256`), checked against the downloaded
## bytes. It matches the hash Nixpkgs pins. That file comes from the same
## host as the tarball, so the OpenPGP signature beside it
## (`libkmahjongg-26.12.0.tar.xz.sig`) was checked too: it verifies against
## Heiko Becker's release key, fingerprint
## `D81C 0CB3 8EB7 25EF 6691  C385 BB46 3350 D6EF 31EF`, as published in
## KDE's release keyring (`sysadmin/release-keyring`,
## `keys/heikobecker@key1.asc`).
## Not built: it needs the Qt 6 and KDE Frameworks closure, which was not
## built in the cloud sandbox.
##
## Version. 26.12.0 is the latest KDE Gear release. Its CMakeLists asks for
## Qt 6.5 and KDE Frameworks 6.0 or later. With the patches below, its
## sources compile against Qt 6.8.3 and KDE Frameworks 6.8.0 (checked outside
## Reprobuild, with the nixos-24.11 packages), so the catalog's Qt 6.8.1 and
## Frameworks 6.10.0 are expected to build it.
##
## API documentation. 26.12.0 includes `ECMGenerateQDoc` and calls
## `ecm_generate_qdoc`, which first ship with extra-cmake-modules 6.11; the
## catalog pins 6.10.0, whose CMake step stops there.
## `LibkmahjonggSrcPatches` makes the include optional and calls
## `ecm_generate_qdoc` only when it exists, so the build skips the QDoc API
## documentation instead. Nixpkgs builds against a newer ECM and needs no
## patch.
##
## SVGZ. Tile sets and backgrounds are installed as SVGZ, compressed by 7-Zip
## when CMake finds `7zz` and by `gzip -9 -n` otherwise, and shrunk by
## svgcleaner when it is found. Neither 7-Zip nor svgcleaner is in the
## catalog, so both lookups are switched off and gzip always compresses.
##
## Prior art: Nixpkgs (`pkgs/kde/gear/libkmahjongg`) adds 7-Zip, svgcleaner
## and Qt SVG to the common KDE inputs, sets no options of its own and
## applies no patches. Spack has no KDE Gear packages. The SVG rendering
## checks (`BUILD_SVG_CHECKS`) stay at upstream's OFF.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibkmahjonggVersion* = "26.12.0"
  LibkmahjonggSourceUrl* =
    "https://download.kde.org/stable/release-service/26.12.0/src/" &
    "libkmahjongg-26.12.0.tar.xz"
  LibkmahjonggSourceHash* =
    "109a00a50937cca7cbfa486d133163e20172aa7511b2a5b82dd4ac1a44c8f9c3"
  LibkmahjonggSourceRepository* = "https://invent.kde.org/games/libkmahjongg"
  LibkmahjonggNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "gzip",
  ]
  LibkmahjonggBuildDeps* = [
    "extra-cmake-modules >=6.0",
    "qt6-base >=6.5",
    "qt6-svg >=6.5",
    "kconfig >=6.0",
    "kconfigwidgets >=6.0",
    "kcoreaddons >=6.0",
    "kwidgetsaddons >=6.0",
    "ki18n >=6.0",
  ]
  LibkmahjonggRuntimeDeps* = [
    "qt6-base >=6.5",
    "qt6-svg >=6.5",
  ]
  LibkmahjonggQDocInclude* = "include(ECMGenerateQDoc)"
  LibkmahjonggQDocCall* =
    "ecm_generate_qdoc(KMahjongglib libkmahjongg.qdocconf)"
  LibkmahjonggSrcPatches* = [
    # Build with extra-cmake-modules 6.10, which has no ECMGenerateQDoc (see
    # the header). Each pattern matches one line of the 26.12.0 sources.
    "sed -i 's/^" & LibkmahjonggQDocInclude & "$/" &
      "include(ECMGenerateQDoc OPTIONAL)/' src/CMakeLists.txt",
    "sed -i 's/^" & LibkmahjonggQDocCall & "$/" &
      "if(COMMAND ecm_generate_qdoc)\\n    " & LibkmahjonggQDocCall &
      "\\nendif()/' src/src/CMakeLists.txt",
  ]
  LibkmahjonggCmakeOptions* = [
    "BUILD_TESTING=OFF",
    "BUILD_SVG_CHECKS=OFF",
    "CMAKE_BUILD_TYPE=Release",
    # gzip compresses the SVGZ files on every host (see the header).
    "CMAKE_DISABLE_FIND_PACKAGE_7Zip=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_svgcleaner=ON",
  ]

package libkmahjonggSource:
  versions:
    "26.12.0":
      sourceRevision = "v" & LibkmahjonggVersion
      sourceUrl = LibkmahjonggSourceUrl
      sourceRepository = LibkmahjonggSourceRepository

  fetch:
    url: LibkmahjonggSourceUrl
    sha256: LibkmahjonggSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"
    ## Compresses the tile sets and backgrounds to SVGZ.
    "gzip"

  buildDeps:
    ## `find_package(ECM 6.0.0)`; 6.10 needs `LibkmahjonggSrcPatches`.
    "extra-cmake-modules >=6.0"
    ## Qt6 Core and Gui; Svg.
    "qt6-base >=6.5"
    "qt6-svg >=6.5"
    ## `find_package(KF6 6.0.0 REQUIRED COMPONENTS ...)`.
    "kconfig >=6.0"
    "kconfigwidgets >=6.0"
    "kcoreaddons >=6.0"
    "kwidgetsaddons >=6.0"
    "ki18n >=6.0"

  config:
    discard

  library libKMahjongg6:
    ## `libKMahjongg6.so.6`, its headers and the `KMahjongglib6` CMake
    ## package that KMahjongg looks up.
    discard

  build:
    setCurrentOwningPackageOverride("libkmahjonggSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @LibkmahjonggCmakeOptions,
        srcPatches = @LibkmahjonggSrcPatches)
      discard pkg.library("libKMahjongg6")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.5"
    "qt6-svg >=6.5"
