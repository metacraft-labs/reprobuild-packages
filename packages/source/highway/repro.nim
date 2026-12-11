## Google Highway built from the upstream release tarball.
##
## Highway is the portable SIMD layer libjxl is written against. C++17,
## CMake; it installs `libhwy`, `libhwy_contrib`, their pkg-config files
## and the CMake package `hwy`.
##
## Source: the `highway-1.4.0.tar.gz` release asset upstream uploads to its
## GitHub release. Upstream publishes no checksum file (only a detached
## signature, not checked here), so the SHA-256 was computed over bytes
## downloaded from that URL; a local `git archive` of the 1.4.0 tag
## reproduces them byte for byte.
##
## Build status: built in the cloud sandbox (V2).
##
## Options mirror Spack's `highway` variants `shared` (default on; upstream
## defaults to static) and `examples` (default off), plus upstream's
## `HWY_ENABLE_CONTRIB` as `contrib` (default on, as Nixpkgs ships it).
## Tests are off: they need googletest, which the catalog does not carry
## (`HWY_SYSTEM_GTEST=ON` keeps the build from cloning it even so). The
## install directories are relative, as Nixpkgs sets them, because the
## `.pc` files are written from them. Nixpkgs' patches are not carried: one
## moves contrib into a separate Nix output, the other only touches a test
## header. Nixpkgs also copies `hwy/tests/*.h` into the install when tests
## are off; nothing in this catalog includes them, so that is not done.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HighwayVersion* = "1.4.0"
  HighwaySourceUrl* =
    "https://github.com/google/highway/releases/download/" & HighwayVersion &
      "/highway-" & HighwayVersion & ".tar.gz"
  HighwaySourceHash* =
    "36f672ab48ddb3c8555e9e89e16fe400cd7d16c6eb455a1a3d0c146a63ababdc"
  HighwaySourceRepository* = "https://github.com/google/highway"
  # Outside the source tree: upstream ships a top-level `BUILD` file.
  HighwayBuildDir* = ".repro/build/highway"
  HighwayFixedCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_INSTALL_INCLUDEDIR=include",
    "HWY_ENABLE_TESTS=OFF",
    "BUILD_TESTING=OFF",
    "HWY_SYSTEM_GTEST=ON",
    "HWY_ENABLE_INSTALL=ON",
    "HWY_WARNINGS_ARE_ERRORS=OFF",
  ]
  HighwayNativeBuildDeps* = [
    "cmake >=3.10",
    "ninja >=1.10",
    "gcc >=11",
  ]

proc highwayCacheVars*(shared, contrib, examples: bool): seq[string] =
  ## The CMake cache entries for the given recipe options.
  proc onOff(b: bool): string = (if b: "ON" else: "OFF")
  result = @HighwayFixedCacheVars
  result.add("BUILD_SHARED_LIBS=" & onOff(shared))
  result.add("HWY_ENABLE_CONTRIB=" & onOff(contrib))
  result.add("HWY_ENABLE_EXAMPLES=" & onOff(examples))

package highwaySource:
  versions:
    "1.4.0":
      sourceRevision = HighwayVersion
      sourceUrl = HighwaySourceUrl
      sourceRepository = HighwaySourceRepository

  fetch:
    url: HighwaySourceUrl
    sha256: HighwaySourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.10"
    "ninja >=1.10"
    ## C++17 for the library itself; consumers need only C++11.
    "gcc >=11"

  config:
    ## Build shared libraries (Spack variant `shared`).
    sharedLibs: bool = true
    ## Build and install `libhwy_contrib` (`HWY_ENABLE_CONTRIB`).
    contrib: bool = true
    ## Build upstream's examples, which are never installed (Spack
    ## variant `examples`).
    examples: bool = false

  library libhwy:
    discard

  library libhwy_contrib:
    discard

  build:
    let sharedLibs = readConfigurable[bool]("package.highwaySource.sharedLibs")
    let contrib = readConfigurable[bool]("package.highwaySource.contrib")
    let examples = readConfigurable[bool]("package.highwaySource.examples")
    setCurrentOwningPackageOverride("highwaySource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = HighwayBuildDir,
        generator = "Ninja",
        cacheVars = highwayCacheVars(sharedLibs, contrib,
          examples))
      discard pkg.library("libhwy")
      if contrib:
        discard pkg.library("libhwy_contrib")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
