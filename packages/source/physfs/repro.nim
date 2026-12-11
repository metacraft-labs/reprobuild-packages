## PhysicsFS (physfs) built from its upstream release.
##
## PhysicsFS gives a program one read-only search path over directories and
## archives (ZIP, 7z, ISO9660, GRP, WAD, HOG, MVL, QPAK, SLB, VDF) and one
## write directory. SDL games such as Neverball read their data through it.
##
## Source: upstream tags its releases (`release-3.2.0`, commit eb3383b5) but
## publishes no release archive and no checksum, so the fetch pins Debian's
## `libphysfs_3.2.0.orig.tar.gz`, a GitHub snapshot of that tag (its top
## directory is `icculus-physfs-eb3383b`). Its SHA-256 is the one Debian
## records in `libphysfs_3.2.0-1.dsc`; the bytes downloaded on 2026-12-10
## matched it. The URL is snapshot.debian.org's permanent copy of the file
## (first seen in the archive on 2026-01-21), which stays when Debian's pool
## moves past 3.2.0.
##
## License: zlib.
## Verification: built from this recipe with `repro build` (path-provisioned
## tools); `pkg-config --modversion physfs` on the install reports 3.2.0.
##
## Build: upstream's CMake project, as the catalog's other CMake libraries are
## built (Ninja, a release build, `lib/` for the libraries). Upstream's
## defaults are kept for every archive format and for both the shared library
## and the static archive. Three changes:
##
## * `cmake_minimum_required` is raised from 3.0 to 3.5, the oldest policy
##   level CMake 4 accepts, so CMake 3 and 4 configure it the same way
##   (Nixpkgs' sed, Debian's `01-cmake-version.diff`, upstream f7d24ce).
## * The `test_physfs` shell is not built (`PHYSFS_BUILD_TEST=OFF`): it links
##   readline whenever CMake happens to find it, which would make the build
##   depend on the host. Nixpkgs builds it for its install check.
## * The API reference is not set up (`PHYSFS_BUILD_DOCS=OFF`): it needs
##   Doxygen, which the catalog does not build, and nothing reads it at run
##   time. Nixpkgs lists Doxygen.
##
## Upstream forces `CMAKE_SKIP_RPATH`; Nixpkgs drops that so `test_physfs`
## finds the library in its store path. Neither applies here.
##
## Prior art: Nixpkgs `pkgs/development/libraries/physfs/default.nix` (its
## zlib input is unused: 3.x carries its own inflate and LZMA code). Spack has
## no physfs package. Neither exposes an option, so this recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PhysfsVersion* = "3.2.0"
  PhysfsSourceUrl* =
    "https://snapshot.debian.org/archive/debian/20260121T143143Z/" &
      "pool/main/libp/libphysfs/libphysfs_" & PhysfsVersion & ".orig.tar.gz"
  PhysfsSourceHash* =
    "c0e718a1f5ba464570a383c12771879aeddb5dabcc3385acc5f14a4c26b93301"
  PhysfsSourceRepository* = "https://github.com/icculus/physfs"
  PhysfsCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "PHYSFS_BUILD_SHARED=ON",
    "PHYSFS_BUILD_STATIC=ON",
    "PHYSFS_BUILD_TEST=OFF",
    "PHYSFS_BUILD_DOCS=OFF",
  ]
  PhysfsSrcPatches* = [
    # CMake 4 refuses a project whose minimum is below 3.5 (Nixpkgs' sed).
    "sed -i '/^cmake_minimum_required/Is/VERSION [0-9][0-9.]*/VERSION 3.5/' " &
      "src/CMakeLists.txt",
  ]
  PhysfsNativeBuildDeps* = [
    "cmake >=3.5",
    "ninja >=1.10",
    "gcc >=11",
    "sed",
  ]

package physfsSource:
  versions:
    "3.2.0":
      sourceRevision = "release-" & PhysfsVersion
      sourceUrl = PhysfsSourceUrl
      sourceRepository = PhysfsSourceRepository

  fetch:
    url: PhysfsSourceUrl
    sha256: PhysfsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.5"
    "ninja >=1.10"
    "gcc >=11"
    ## Raises `cmake_minimum_required` before configuring.
    "sed"

  config:
    discard

  library physfs:
    ## `libphysfs.so.1` and `libphysfs.a`, with `physfs.h`, `physfs.pc` and
    ## the `PhysFS` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("physfsSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @PhysfsCmakeOptions,
        allowSourceWrites = true,
        srcPatches = @PhysfsSrcPatches)
      discard pkg.library("physfs")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
