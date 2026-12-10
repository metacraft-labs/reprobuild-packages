## mold 2.42.1 built from its upstream tagged source.
##
## mold is the fast ELF linker, a drop-in replacement for GNU ld.
##
## Version: 2.42.1, the last release built with CMake. mold 3.0.0 is a
## rewrite in Rust whose Cargo build depends on a git crate; it needs a
## separate recipe.
##
## Source: upstream publishes no source archive of its own, only the tag, so
## the fetch pins GitHub's tag archive. Spack records the SHA-256 below for
## that URL; Fedora's SHA-512 for the same archive matches the bytes we
## downloaded, and `git archive` of the `v2.42.1` tag reproduces them.
##
## Build: CMake, Release. zlib and zstd come from the catalog. mold falls
## back silently to its bundled copies when it cannot find them, so the
## bundled copies are deleted first and a missing library is a configure
## error, as Fedora does. mimalloc and oneTBB are mold's vendored copies,
## linked statically, because the catalog packages neither. nixpkgs, Spack
## and Fedora use system mimalloc and TBB instead. BLAKE3 is mold's bundled
## copy too: the lookup for a system one is disabled, so a copy on the build
## host cannot be picked up. Tests and LTO are off.
##
## mold finds `mold-wrapper.so`, the preload library behind `mold -run`, next
## to itself or at `../lib/mold/`, so the install can be relocated.
##
## Status: built in the cloud sandbox (V2); smoke-tested by linking and running
## a program through `gcc -B`, and with `mold -run`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MoldVersion* = "2.42.1"
  MoldSourceRepository* = "https://github.com/rui314/mold"
  MoldSourceUrl* =
    MoldSourceRepository & "/archive/refs/tags/v" & MoldVersion & ".tar.gz"
  MoldSourceHash* =
    "0580221bfdad7148ceeafd0ad3c1c7b3ca9e66b45950405230cc3f81a205c816"
  MoldCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_TESTING=OFF",
    # Mostly-static links the bundled zlib and zstd instead of the
    # catalog's.
    "MOLD_MOSTLY_STATIC=OFF",
    "MOLD_LTO=OFF",
    "MOLD_USE_MOLD=OFF",
    "MOLD_USE_MIMALLOC=ON",
    "MOLD_USE_SYSTEM_MIMALLOC=OFF",
    "MOLD_USE_SYSTEM_TBB=OFF",
    "CMAKE_DISABLE_FIND_PACKAGE_BLAKE3=ON",
  ]
  MoldDropBundledLibrariesPatch* =
    "rm -rf src/third-party/zlib src/third-party/zstd"
  MoldNativeBuildDeps* = [
    "cmake >=3.18",
    "ninja >=1.10",
    "gcc >=11",
    "rm",
  ]
  MoldBuildDeps* = [
    "zlib",
    "zstd",
  ]

package moldSource:
  versions:
    "2.42.1":
      sourceRevision = "v2.42.1"
      sourceUrl = MoldSourceUrl
      sourceRepository = MoldSourceRepository

  fetch:
    url: MoldSourceUrl
    sha256: MoldSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The vendored mimalloc requires CMake 3.18.
    "cmake >=3.18"
    "ninja >=1.10"
    ## C++20; upstream recommends GCC 10.2 or newer.
    "gcc >=11"
    ## Deletes the bundled zlib and zstd before configuring.
    "rm"

  buildDeps:
    "zlib"
    "zstd"

  config:
    discard

  executable mold:
    discard

  build:
    setCurrentOwningPackageOverride("moldSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @MoldCacheVars,
        srcPatches = @[MoldDropBundledLibrariesPatch])
      discard pkg.executable("mold")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib"
    "zstd"
