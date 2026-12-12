## KDNSSD, the KDE Frameworks DNS-SD (Zeroconf) service-discovery library,
## built from its KDE Frameworks 6.10.0 release tarball.
##
## libkdegames requires `KF6DNSSD` in its `find_package(KF6 ... REQUIRED)`
## call, for the network-game code of its private library. That is its only
## consumer, and libkdegames is not in the catalog yet. 6.10.0 is the KDE
## Frameworks release every other KF6 recipe here pins.
##
## Digest: the SHA-256 that download.kde.org publishes beside the tarball
## (`kdnssd-6.10.0.tar.xz.sha256`), checked against the downloaded bytes.
## That file comes from the same host as the tarball, so the OpenPGP
## signature beside it (`kdnssd-6.10.0.tar.xz.sig`) was checked too: it
## verifies against Nicolas Fella's release key, fingerprint
## `90A9 68AC A845 37CC 27B9  9EAF 2C8D F587 A6D4 AAC1`, as published in KDE's
## release keyring (`sysadmin/release-keyring`, `keys/nicolasfella@key1.asc`).
## Not built: its consumers need the Qt 6 and KDE Frameworks closure, which
## was not built in the cloud sandbox.
##
## Backend. Upstream uses Avahi's D-Bus API when `FindAvahi` finds Avahi,
## else Apple's DNSSD (`dns_sd.h`), else a stub that discovers no services.
## Nixpkgs builds it with Avahi (`pkgs/kde/frameworks/kdnssd`). This catalog
## packages neither Avahi nor DNSSD, so both lookups are switched off and the
## stub is built on every host instead of whatever the build machine has;
## turning `avahi` on is the follow-up once an Avahi recipe exists. Spack has
## no KDE Frameworks packages.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KdnssdVersion* = "6.10.0"
  KdnssdSourceUrl* =
    "https://download.kde.org/stable/frameworks/6.10/kdnssd-6.10.0.tar.xz"
  KdnssdSourceHash* =
    "fd8f08501fc40b9a29fc370f7f7871083f2489922e1bd50bc5b0fd78017daa27"
  KdnssdSourceRepository* = "https://invent.kde.org/frameworks/kdnssd"
  KdnssdNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
  ]
  KdnssdBuildDeps* = [
    "extra-cmake-modules >=6.10",
    "qt6-base >=6.6",
  ]
  KdnssdCmakeOptions* = [
    "BUILD_TESTING=OFF",
    "BUILD_QCH=OFF",
    "CMAKE_BUILD_TYPE=Release",
    # The stub backend, on every host (see the header).
    "CMAKE_DISABLE_FIND_PACKAGE_Avahi=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_DNSSD=ON",
  ]

package kdnssdSource:
  versions:
    "6.10.0":
      sourceRevision = "v" & KdnssdVersion
      sourceUrl = KdnssdSourceUrl
      sourceRepository = KdnssdSourceRepository

  fetch:
    url: KdnssdSourceUrl
    sha256: KdnssdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    ## `find_package(ECM 6.10.0)`.
    "extra-cmake-modules >=6.10"
    ## Qt6 Network (6.6 or later); Qt6 DBus only with the Avahi backend.
    "qt6-base >=6.6"

  config:
    discard

  library libKF6DNSSD:
    ## `libKF6DNSSD.so.6`, its headers under `include/KF6/KDNSSD` and the
    ## `KF6DNSSD` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("kdnssdSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @KdnssdCmakeOptions)
      discard pkg.library("libKF6DNSSD")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "qt6-base >=6.6"
