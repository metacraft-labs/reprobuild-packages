## black-hole-solver -- Shlomi Fish's solver for the Black Hole, Golf and
## All in a Row solitaire games, built from its 1.14.0 release tarball.
##
## It provides `libblack_hole_solver`, which KPatience links for its Golf and
## Black Hole hints and winnable deals, and the `black-hole-solve` command.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/black-hole-solver` (PATH tool profile, with the
## build host's GCC 13.3; rinutils and `perl-with-modules` from their catalog
## source recipes) produced a `black-hole-solve` reporting
## `black-hole-solver version 1.14.0` and `Library version 1.14.0`, and
## `pkg-config --modversion libblack-hole-solver` answers `1.14.0`. Its
## solution of upstream's test deal 26464608654870335080 matches upstream's
## expected output byte for byte.
##
## Digest: upstream publishes no checksum, so the SHA-256 was computed over
## the bytes downloaded from fc-solve.shlomifish.org. It matches the hash
## Nixpkgs pins, and the file's SHA-512 matches the one in Fedora's package
## sources.
##
## Build-time generators. `scripts/gen-c-lookup-files.pl` needs the CPAN
## module Path::Tiny, and `scripts/source_filter.py` needs only the Python
## standard library. CMake runs the generator with the Perl that
## `find_package(Perl)` finds, so the recipe builds with
## `perl-with-modules`, the catalog's Perl with Path::Tiny in its library,
## as Nixpkgs builds with `perl.withPackages (ps: [ ps.PathTiny ])`. CMake
## finds that Perl first: the build puts its dependencies' prefixes on
## `CMAKE_PREFIX_PATH`, which CMake searches before the `PATH`. The man page
## is written by `cmake/pod2man-wrapper.pl`, which runs `pod2man` from the
## `PATH`. In path mode that is the build host's, because the `/usr/bin`
## that holds `cmake` comes first, and it runs under the host's Perl, which
## perl-with-modules keeps its library away from.
##
## Source tree. Upstream's CMakeLists configures the RPM spec file
## `black-hole-solver.spec` beside the sources, but a build here must leave
## the fetched sources untouched, so `BlackHoleSolverSrcPatches` writes it
## to the build tree instead. Nothing installs it. The same patches give
## the two generators that CMake also runs at configure time
## (`gen-c-lookup-files.pl` and `source_filter.py`) the build tree as their
## working directory, as their build-time rules already have. Without that
## they write `can_move.c`, `can_move.h` and `generated/` into the
## directory CMake was started from, which here is the recipe's own.
##
## Prior art: Nixpkgs (`pkgs/by-name/bl/black-hole-solver/package.nix`, read
## at nixpkgs 52b65942f98289713f78f55a5c07b160c53c3fb4) uses CMake, Perl with
## Path::Tiny, pkg-config, Python 3 and rinutils, sets no CMake options and
## applies no patches. Its `patchShebangs ./scripts` is not needed here:
## CMake starts each script through its interpreter (`perl`, `python3`),
## never by its `#!` line. Spack has no black-hole-solver package. Choices
## made here:
## - `FCS_WITH_TEST_SUITE=OFF`, because the tests do not run in the build.
## - `FCS_AVOID_TCMALLOC=ON`, so that an installed gperftools on the build
##   machine cannot change the link. Nixpkgs has no gperftools input either.
## - The bundled xxHash stays (`USE_SYSTEM_XXHASH` OFF), as upstream and
##   Nixpkgs ship it.
## - Only the shared library is built (`BUILD_STATIC_LIBRARY` OFF), as
##   upstream and Nixpkgs default to.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BlackHoleSolverVersion* = "1.14.0"
  BlackHoleSolverSourceUrl* =
    "https://fc-solve.shlomifish.org/downloads/fc-solve/" &
    "black-hole-solver-1.14.0.tar.xz"
  BlackHoleSolverSourceHash* =
    "5c47bd093dbb160f4b090fd670ab7c12b4371d39b17b3bbd8c6c4a12975557c0"
  BlackHoleSolverSourceRepository* =
    "https://github.com/shlomif/black-hole-solitaire"
  BlackHoleSolverSourceRevision* = "c-solver/releases/1.14.0"
  BlackHoleSolverNativeBuildDeps* = [
    "cmake >=3.15",
    "ninja >=1.10",
    "gcc >=11",
    "perl-with-modules",
    "python3 >=3.6",
    "pkg-config",
  ]
  BlackHoleSolverBuildDeps* = [
    "rinutils >=0.10",
  ]
  BlackHoleSolverCmakeOptions* = [
    "FCS_WITH_TEST_SUITE=OFF",
    "FCS_AVOID_TCMALLOC=ON",
    "USE_SYSTEM_XXHASH=OFF",
    "BUILD_STATIC_LIBRARY=OFF",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
  ]
  BlackHoleSolverSrcPatches* = [
    # Configure the RPM spec file into the build tree, not beside the
    # sources (see the header). The pattern matches one line of the 1.14.0
    # CMakeLists.txt.
    r"sed -i 's|^\( *\)\${CMAKE_CURRENT_SOURCE_DIR}/" &
      r"\${CPACK_PACKAGE_NAME}\.spec$|\1${CMAKE_CURRENT_BINARY_DIR}/" &
      r"${CPACK_PACKAGE_NAME}.spec|' src/CMakeLists.txt",
    # Run the two configure-time generator calls in the build tree (see
    # the header). The pattern matches both lines.
    r"sed -i 's|^EXECUTE_PROCESS(COMMAND \${cmd} RESULT_VARIABLE ret)$|" &
      r"EXECUTE_PROCESS(COMMAND ${cmd} RESULT_VARIABLE ret " &
      r"WORKING_DIRECTORY ""${CMAKE_CURRENT_BINARY_DIR}"")|' " &
      r"src/CMakeLists.txt",
  ]

package blackHoleSolverSource:
  versions:
    "1.14.0":
      sourceRevision = BlackHoleSolverSourceRevision
      sourceUrl = BlackHoleSolverSourceUrl
      sourceRepository = BlackHoleSolverSourceRepository

  fetch:
    url: BlackHoleSolverSourceUrl
    sha256: BlackHoleSolverSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.15"
    "ninja >=1.10"
    "gcc >=11"
    ## `scripts/gen-c-lookup-files.pl` runs at configure time and needs
    ## Path::Tiny (see the header).
    "perl-with-modules"
    ## `scripts/source_filter.py`, standard library only.
    "python3 >=3.6"
    "pkg-config"

  buildDeps:
    ## `find_package(Rinutils)`; without it, CMake tries a `git clone`.
    "rinutils >=0.10"

  config:
    discard

  library libblack_hole_solver:
    ## `libblack_hole_solver.so.1`, `black-hole-solver/*.h` and
    ## `libblack-hole-solver.pc`, which KPatience looks up.
    discard

  executable `black-hole-solve`:
    discard

  build:
    setCurrentOwningPackageOverride("blackHoleSolverSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @BlackHoleSolverCmakeOptions,
        srcPatches = @BlackHoleSolverSrcPatches)
      discard pkg.library("libblack_hole_solver")
      discard pkg.executable("black-hole-solve")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
