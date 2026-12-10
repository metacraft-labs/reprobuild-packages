## rinutils built from the upstream 0.10.3 release.
##
## rinutils is Shlomi Fish's header-only C library of small helpers (bit
## readers and writers, string, allocation and time wrappers). fortune-mod
## compiles against its headers; nothing links a rinutils library, because
## there is none.
##
## ## Source and digest
##
## The tarball is the release asset upstream uploads to GitHub. Upstream
## publishes no checksum or signature for it, so the SHA-256 below is of
## bytes downloaded from that URL for this recipe. Nixpkgs pins the same
## digest for the same URL.
##
## Built in the cloud sandbox (V2).
##
## ## Build
##
## A CMake project that only installs: the headers under
## `include/rinutils`, `librinutils.pc` and the `Rinutils` CMake package
## configuration. The release bundles `cmake/Shlomif_Common.cmake`, so the
## bootstrap's fallback download of that module never runs.
## `CMAKE_INSTALL_LIBDIR=lib` keeps GNUInstallDirs from choosing a
## multiarch directory on a Debian-like build host, so where the `.pc` and
## CMake files land does not depend on the host. The test suite needs
## cmocka and Perl and is off by default upstream; it stays off, as in
## Nixpkgs.
##
## The bundled `Shlomif_Common.cmake` runs Perl while configuring, so Perl
## is a native build dependency, as in Nixpkgs (`[ cmake perl ]`). Configure
## also writes `rinutils.spec` (an RPM spec) next to `CMakeLists.txt`, so
## this recipe allows writes to the extracted source tree.
##
## Upstream's generated `RinutilsConfigVersion.cmake` reports version
## 1.2.3 instead of 0.10.3. A consumer that asks for a minimum version
## (`find_package(Rinutils 0.10)`) gets the wrong answer; fortune-mod asks
## for none.
##
## Prior art: Nixpkgs `pkgs/by-name/ri/rinutils/package.nix`. Spack does
## not package rinutils. Neither exposes a build option.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RinutilsVersion* = "0.10.3"
  RinutilsRepository* = "https://github.com/shlomif/rinutils"
  RinutilsSourceUrl* =
    RinutilsRepository & "/releases/download/" & RinutilsVersion &
      "/rinutils-" & RinutilsVersion & ".tar.xz"
  RinutilsSourceSha256* =
    "f9e527d37a6cc8c7b8870ada63caa24f32ab0d29fd1116df3ebb686583030955"
  RinutilsBuildDir* = ".repro/build/rinutils"
  RinutilsCmakeOptions* = [
    "CMAKE_INSTALL_LIBDIR=lib",
    "WITH_TEST_SUITE=OFF",
  ]
  RinutilsNativeBuildDeps* = [
    "cmake >=3.5",
    "ninja",
    "gcc >=11",
    "perl",
  ]

package rinutilsSource:
  versions:
    "0.10.3":
      sourceRevision = RinutilsVersion
      sourceUrl = RinutilsSourceUrl
      sourceRepository = RinutilsRepository

  fetch:
    url: RinutilsSourceUrl
    sha256: RinutilsSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.5"
    "ninja"
    ## `project(rinutils)` enables C and C++, so configure probes both
    ## compilers even though nothing is compiled.
    "gcc >=11"
    ## `cmake/Shlomif_Common.cmake` runs Perl at configure time.
    "perl"

  config:
    discard

  # Header-only: no `library` or `executable` artifact. The install-tree
  # mirror publishes `include/`, `lib/pkgconfig/` and `lib/cmake/` for the
  # packages that build against it.

  build:
    setCurrentOwningPackageOverride("rinutilsSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = RinutilsBuildDir,
        generator = "Ninja",
        cacheVars = @RinutilsCmakeOptions,
        # Configure writes `rinutils.spec` into the source tree.
        allowSourceWrites = true)
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
