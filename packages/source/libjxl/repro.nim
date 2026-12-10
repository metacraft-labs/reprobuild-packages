## libjxl, the JPEG XL reference library, built from the upstream tag.
##
## C++17, CMake. Built against the catalog's highway, brotli and lcms2
## instead of the git submodules upstream vendors under `third_party/`.
##
## Source: upstream publishes no source tarball and no checksums (its
## release assets are binaries), so the fetch pins the GitHub tag archive,
## which carries no submodules. Its SHA-256 was computed over the copy of
## that tarball downloaded from Gentoo's distfiles mirror (Gentoo's
## recorded SHA-512 and size match it); a local `git archive` of the
## v0.13.0 tag piped through `gzip -n` reproduces the same bytes, and
## Homebrew, Conan and FreeBSD record the same digest for the tag archive.
##
## Build status: built in the cloud sandbox (V2).
##
## Flags follow Nixpkgs' `libjxl` (`JPEGXL_FORCE_SYSTEM_BROTLI`, `_HWY`,
## `_LCMS2`, `JPEGXL_ENABLE_SKCMS=OFF`) and Spack's (system brotli and
## highway). Because the tag archive has no submodules, sjpeg is off too
## (Nixpkgs keeps it from its submodule checkout) and so are the upstream
## tests, which need gtest and the separate testdata repository. The
## command-line tools (cjxl, djxl, jxlinfo), Nixpkgs' gdk-pixbuf loader
## (`enablePlugins`), the benchmark, viewers, JNI, man pages and docs are
## off: this recipe provides the libraries. `sharedLibs` sets only
## `BUILD_SHARED_LIBS`. It does not set `JPEGXL_STATIC`: that switch builds
## fully static binaries (`-static`, and `.a`-only library lookups for
## brotli, highway and lcms2), which cannot configure against the catalog's
## shared dependencies; Nixpkgs ties it to a fully static host platform.
## `JPEGXL_VERSION` is passed because a tarball has no git metadata to read
## it from.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibjxlVersion* = "0.13.0"
  LibjxlSourceUrl* =
    "https://github.com/libjxl/libjxl/archive/refs/tags/v" & LibjxlVersion &
      ".tar.gz"
  LibjxlSourceHash* =
    "24d18c9af2d1f5a17730b3f8d3f70a5c16e5ac303f5d9d5fe9dc00cf7ca82af2"
  LibjxlSourceRepository* = "https://github.com/libjxl/libjxl"
  LibjxlBuildDir* = ".repro/build/libjxl"
  LibjxlFixedCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "JPEGXL_VERSION=" & LibjxlVersion,
    "BUILD_TESTING=OFF",
    "JPEGXL_FORCE_SYSTEM_BROTLI=ON",
    "JPEGXL_FORCE_SYSTEM_HWY=ON",
    "JPEGXL_FORCE_SYSTEM_LCMS2=ON",
    "JPEGXL_ENABLE_SKCMS=OFF",
    "JPEGXL_ENABLE_SJPEG=OFF",
    "JPEGXL_ENABLE_TOOLS=OFF",
    "JPEGXL_ENABLE_DEVTOOLS=OFF",
    "JPEGXL_ENABLE_BENCHMARK=OFF",
    "JPEGXL_ENABLE_EXAMPLES=OFF",
    "JPEGXL_ENABLE_MANPAGES=OFF",
    "JPEGXL_ENABLE_JNI=OFF",
    "JPEGXL_ENABLE_PLUGINS=OFF",
    "JPEGXL_ENABLE_DOXYGEN=OFF",
    "JPEGXL_ENABLE_OPENEXR=OFF",
    "JPEGXL_ENABLE_VIEWERS=OFF",
    "JPEGXL_ENABLE_TCMALLOC=OFF",
    "JPEGXL_ENABLE_FUZZERS=OFF",
    "JPEGXL_BUNDLE_LIBPNG=OFF",
  ]
  LibjxlNativeBuildDeps* = [
    "cmake >=3.16",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  LibjxlBuildDeps* = [
    "highway >=1.0.7",
    "brotli",
    "lcms2 >=2.12",
  ]

proc libjxlCacheVars*(shared: bool): seq[string] =
  ## The CMake cache entries for the given recipe options.
  result = @LibjxlFixedCacheVars
  result.add("BUILD_SHARED_LIBS=" & (if shared: "ON" else: "OFF"))

package libjxlSource:
  versions:
    "0.13.0":
      sourceRevision = "v" & LibjxlVersion
      sourceUrl = LibjxlSourceUrl
      sourceRepository = LibjxlSourceRepository

  fetch:
    url: LibjxlSourceUrl
    sha256: LibjxlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    ## C++17; C and C++ must come from the same compiler family.
    "gcc >=11"
    ## brotli and highway are found through pkg-config. lcms2 is not: the
    ## bundled `FindLCMS2.cmake` asks pkg-config for `libLCMS2`, which no
    ## lcms2 install provides (it ships `lcms2.pc`), so it falls back to
    ## `find_path`/`find_library` on the prefix path.
    "pkg-config"

  buildDeps:
    ## SIMD dispatch for the codec (`JPEGXL_FORCE_SYSTEM_HWY`).
    "highway >=1.0.7"
    ## The Brotli coder JPEG XL's metadata boxes use.
    "brotli"
    ## Colour management behind `libjxl_cms` (skcms is off).
    "lcms2 >=2.12"

  config:
    ## Build shared libraries; off builds static ones (`BUILD_SHARED_LIBS`
    ## only, not upstream's fully static `JPEGXL_STATIC`).
    sharedLibs: bool = true

  library libjxl:
    discard

  library libjxl_threads:
    discard

  library libjxl_cms:
    discard

  build:
    let sharedLibs = readConfigurable[bool]("package.libjxlSource.sharedLibs")
    setCurrentOwningPackageOverride("libjxlSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = LibjxlBuildDir,
        generator = "Ninja",
        cacheVars = libjxlCacheVars(sharedLibs))
      discard pkg.library("libjxl")
      discard pkg.library("libjxl_threads")
      discard pkg.library("libjxl_cms")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "highway >=1.0.7"
    "brotli"
    "lcms2 >=2.12"
