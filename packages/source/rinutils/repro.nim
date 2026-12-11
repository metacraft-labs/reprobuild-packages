## rinutils -- Shlomi Fish's header-only C11 utility library, built from its
## 0.10.3 release tarball.
##
## Both solvers that KPatience builds in, `freecell-solver` and
## `black-hole-solver`, include it. Their release tarballs do not bundle it:
## without an installed rinutils their CMake step falls back to a
## `git clone` at configure time, which a hermetic build cannot do.
##
## Digest: GitHub publishes no checksum for the release asset, so the SHA-256
## was computed over the bytes downloaded from the release page. It matches
## the hash Nixpkgs pins, and the file's SHA-512 matches the one in Fedora's
## package sources.
## Built in the cloud sandbox (V2): `repro build` in path mode, after which
## `pkg-config --modversion librinutils` answers `0.10.3`.
##
## Source tree. Upstream's CMakeLists configures the RPM spec file
## `rinutils.spec` beside the sources, but a build here must leave the
## fetched sources untouched, so `RinutilsSrcPatches` writes it to the
## build tree instead. Nothing installs it.
##
## Upstream's generated `RinutilsConfigVersion.cmake` reports version 1.2.3
## instead of 0.10.3 (seen in this recipe's build output), so a consumer
## that asks CMake for a minimum version (`find_package(Rinutils 0.10)`)
## gets the wrong answer. freecell-solver, black-hole-solver and fortune-mod
## ask for none, and `librinutils.pc` reports 0.10.3.
##
## Prior art: Nixpkgs (`pkgs/by-name/ri/rinutils`) builds it with CMake and
## Perl, which `cmake/Shlomif_Common.cmake` requires at configure time. Its
## `postPatch` works around a `librinutils.pc.in` bug that 0.10.3 fixes
## upstream, so it is not repeated here. Spack has no rinutils package. The
## test suite (`WITH_TEST_SUITE`) stays at upstream's and Nixpkgs' OFF.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RinutilsVersion* = "0.10.3"
  RinutilsSourceUrl* =
    "https://github.com/shlomif/rinutils/releases/download/0.10.3/" &
    "rinutils-0.10.3.tar.xz"
  RinutilsSourceHash* =
    "f9e527d37a6cc8c7b8870ada63caa24f32ab0d29fd1116df3ebb686583030955"
  RinutilsSourceRepository* = "https://github.com/shlomif/rinutils"
  RinutilsNativeBuildDeps* = [
    "cmake >=3.5",
    "ninja >=1.10",
    "gcc >=11",
    "perl >=5.14",
  ]
  RinutilsCmakeOptions* = [
    "WITH_TEST_SUITE=OFF",
    "CMAKE_BUILD_TYPE=Release",
    # `librinutils.pc` and the `Rinutils` CMake package go under
    # `<prefix>/lib`, where the consumers' search paths look.
    "CMAKE_INSTALL_LIBDIR=lib",
  ]
  RinutilsSrcPatches* = [
    # Configure the RPM spec file into the build tree, not beside the
    # sources (see the header). The pattern matches one line of the 0.10.3
    # CMakeLists.txt.
    r"sed -i 's|^\( *\)\${CMAKE_CURRENT_SOURCE_DIR}/" &
      r"\${CPACK_PACKAGE_NAME}\.spec$|\1${CMAKE_CURRENT_BINARY_DIR}/" &
      r"${CPACK_PACKAGE_NAME}.spec|' src/CMakeLists.txt",
  ]

package rinutilsSource:
  versions:
    "0.10.3":
      sourceRevision = RinutilsVersion
      sourceUrl = RinutilsSourceUrl
      sourceRepository = RinutilsSourceRepository

  fetch:
    url: RinutilsSourceUrl
    sha256: RinutilsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.5"
    "ninja >=1.10"
    "gcc >=11"
    ## `cmake/Shlomif_Common.cmake` stops if it finds no Perl.
    "perl >=5.14"

  buildDeps:
    discard

  config:
    discard

  # Header-only: it installs `include/rinutils/*.h`, `librinutils.pc` and
  # the `Rinutils` CMake package, and no compiled artifact, so it registers
  # no library() or executable(). The install mirror publishes the tree to
  # consumers, as for `extra-cmake-modules`.

  build:
    setCurrentOwningPackageOverride("rinutilsSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @RinutilsCmakeOptions,
        srcPatches = @RinutilsSrcPatches)
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
