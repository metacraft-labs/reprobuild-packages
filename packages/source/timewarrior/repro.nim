## Timewarrior, the command-line time tracker, built from its upstream
## release tarball.
##
## Source: the `timew-1.10.0.tar.gz` asset of upstream's v1.10.0 GitHub
## release, the latest stable release. The tarball carries the `libshared`
## submodule. Upstream publishes no checksum; the SHA-256 below was computed
## over the bytes downloaded from the release asset. Built in the cloud
## sandbox (V2): `repro build` in path mode, and the result's
## `timew --version` printed 1.10.0.
##
## Build: upstream's CMake project, as Nixpkgs (`timewarrior`) and Spack
## (`timew`) build it, with no library dependencies beyond the C++17
## toolchain. Upstream's configure step writes `cmake.h` into the source
## tree, so the source root is writable for that step. Nixpkgs regenerates
## the man pages with Asciidoctor; the catalog has no Asciidoctor, and
## without it upstream installs the pages it ships pre-rendered, which are
## the same pages.
##
## Neither Nixpkgs nor Spack exposes a build option for this package, so the
## recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TimewarriorVersion* = "1.10.0"
  TimewarriorSourceRepository* =
    "https://github.com/GothenburgBitFactory/timewarrior"
  TimewarriorSourceUrl* = TimewarriorSourceRepository &
    "/releases/download/v" & TimewarriorVersion & "/timew-" &
    TimewarriorVersion & ".tar.gz"
  TimewarriorSourceHash* =
    "a9c9966cfd9fed6c4d4895dc2de530902e736608f4033799af4fe06edf0dd438"
  TimewarriorBuildDir* = ".repro/build/timewarrior"
  TimewarriorNativeBuildDeps* = [
    "cmake >=3.10",
    "ninja",
    "gcc >=11",
  ]
  TimewarriorCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
  ]

package timewarriorSource:
  versions:
    "1.10.0":
      sourceRevision = "v" & TimewarriorVersion
      sourceUrl = TimewarriorSourceUrl
      sourceRepository = TimewarriorSourceRepository

  fetch:
    url: TimewarriorSourceUrl
    sha256: TimewarriorSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.10"
    "ninja"
    "gcc >=11"

  config:
    discard

  executable timew:
    discard

  build:
    setCurrentOwningPackageOverride("timewarriorSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = TimewarriorBuildDir,
        generator = "Ninja",
        cacheVars = @TimewarriorCmakeOptions,
        # configure_file() writes cmake.h into CMAKE_SOURCE_DIR.
        allowSourceWrites = true)
      discard pkg.executable("timew")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
