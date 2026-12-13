## freecell-solver -- Shlomi Fish's solver for FreeCell, Baker's Game, Eight
## Off, Seahaven Towers, Simple Simon and related solitaire games, built from
## its 6.16.0 release tarball.
##
## It provides `libfreecell-solver`, which KPatience links for its FreeCell,
## Simple Simon and similar hints and winnable deals, and the `fc-solve`
## command with its range and DBM solvers.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/freecell-solver` (PATH tool profile, with the
## build host's GCC 13.3; rinutils, gmp and `perl-with-modules` from their
## catalog source recipes) produced an `fc-solve` reporting
## `libfreecell-solver version 6.16.0`,
## `pkg-config --modversion libfreecell-solver` answers `6.16.0`, and
## `fc-solve` solves Microsoft deal 1. The gmp recipe, with its GCC 15
## configure fix, was built by the same GCC 13.3, and no program links gmp on
## x86_64 (see the DBM solvers below). Built by hand from the same sources with
## `FCS_AVOID_INT128=ON`, `dbm-fc-solver` and `depth-dbm-fc-solver` link that
## gmp, and `depth-dbm-fc-solver` explores the same 70882 positions of deal 1
## as the `__int128` build.
##
## Digest: upstream publishes no SHA-256, so it was computed over the bytes
## downloaded from fc-solve.shlomifish.org (served from SourceForge). The
## MD5 that SourceForge publishes for the file matches, the SHA-256 matches
## the hash Nixpkgs pins, and the SHA-512 matches the one in Fedora's package
## sources.
##
## Build-time generators. CMake stops unless its Perl can load the CPAN
## module Moo, and the C code generators in `scripts/` also load Path::Tiny
## and Template (Template Toolkit). The recipe builds with
## `perl-with-modules`, the catalog's Perl with those distributions in its
## library, and CMake's `find_package(Perl)` finds that Perl first: the
## build puts its dependencies' prefixes on `CMAKE_PREFIX_PATH`, which CMake
## searches before the `PATH`. Upstream runs every generator through the
## `PERL_EXECUTABLE` it found, except the rule that writes `fc-solve.txt`,
## which runs `perl` from the `PATH`. In path mode that is the build host's
## Perl, because the `/usr/bin` that holds `cmake` comes first, and it need
## not have the modules, so `FreecellSolverSrcPatches` points that rule at
## `PERL_EXECUTABLE` too. The generators that write `param.c` and the
## command-line tables need only Python's standard library and `gperf`.
##
## Python modules. When `python3` is on the PATH, upstream's CMakeLists
## insists that the six and pysol_cards modules import, although only the
## test boards (the `boards` target, which only the test suite builds) use
## them. `FreecellSolverSrcPatches` asks for them only when
## `FCS_WITH_TEST_SUITE` is on. The helper scripts installed next to
## `fc-solve` (`make_pysol_freecell_board.py` and friends) still import
## pysol_cards, random2 and six at run time. None of those modules is in the
## catalog, so they are not declared, and those scripts do not run until
## they are.
##
## Source tree. Upstream's CMakeLists configures the RPM spec file
## `freecell-solver.spec` beside the sources, and a target in the default
## build regenerates `fc-solve.txt` there, but a build here must leave the
## fetched sources untouched. `FreecellSolverSrcPatches` writes both to the
## build tree instead. Neither is installed: the man page `fc-solve.6`
## ships in the tarball, and `fc-solve.txt` is installed only when AsciiDoc
## is found. Another patch gives the configure-time call of
## `gen-cmd-line-radix-tree.pl` the build tree as its working directory, as
## its build-time rule already has. Without it, `cmd_line.gperf`,
## `cmd_line_enum.h` and `cmd_line_inc.h` land in the directory CMake was
## started from, which here is the recipe's own.
##
## Prior art: Nixpkgs (`pkgs/by-name/fr/freecell-solver/package.nix`, read at
## nixpkgs 52b65942f98289713f78f55a5c07b160c53c3fb4) builds with CMake,
## Ninja, gperf, Perl with Moo, Path::Tiny and Template Toolkit, pkg-config,
## Python 3 with the modules above, gmp and rinutils. It passes
## `FCS_WITH_TEST_SUITE=OFF` and `BUILD_STATIC_LIBRARY=OFF`, mirrored here,
## and applies no patches. Its other Perl modules (HTML::Template,
## Text::Template, String::ShellQuote, Games::Solitaire::Verify and
## Task::FreecellSolver::Testing) and cmocka serve the test suite, which is
## off there too, so they are not declared. Spack has no freecell-solver
## package. Other choices made here:
## - `FCS_AVOID_TCMALLOC=ON`, so that an installed gperftools on the build
##   machine cannot change the link. Nixpkgs has no gperftools input either.
## - The DBM solvers stay on (`FCS_ENABLE_DBM_SOLVER`, upstream's default),
##   so gmp is a build and run-time dependency, as in Nixpkgs. They use gmp
##   only where the compiler has no `__int128`, or with `FCS_AVOID_INT128`.
##   GCC and Clang have it on 64-bit targets, where upstream's CMakeLists
##   does not look for gmp and nothing links it. It stays declared for the
##   targets that need it.
## - Documentation stays on (`FCS_BUILD_DOCS`, upstream's default). It
##   installs the man page and the AsciiDoc files shipped in the tarball.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FreecellSolverVersion* = "6.16.0"
  FreecellSolverSourceUrl* =
    "https://fc-solve.shlomifish.org/downloads/fc-solve/" &
    "freecell-solver-6.16.0.tar.xz"
  FreecellSolverSourceHash* =
    "71b8882e68f1be62529069018d0c732b75078669077c96348279575849f34313"
  FreecellSolverSourceRepository* = "https://github.com/shlomif/fc-solve"
  FreecellSolverSourceRevision* = "freecell-solver-6.16.0"
  FreecellSolverNativeBuildDeps* = [
    "cmake >=3.15",
    "ninja >=1.10",
    "gcc >=11",
    "perl-with-modules",
    "python3 >=3.6",
    "gperf >=3.0",
    "pkg-config",
  ]
  FreecellSolverBuildDeps* = [
    "rinutils >=0.10",
    "gmp >=6.0",
  ]
  FreecellSolverRuntimeDeps* = [
    "gmp >=6.0",
  ]
  FreecellSolverCmakeOptions* = [
    "FCS_WITH_TEST_SUITE=OFF",
    "BUILD_STATIC_LIBRARY=OFF",
    "FCS_AVOID_TCMALLOC=ON",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
  ]
  FreecellSolverPythonModuleCheck* =
    "IF (NOT \"${_PYTHON3}\" STREQUAL \"_PYTHON3-NOTFOUND\")"
  FreecellSolverTestOnlyPythonModuleCheck* =
    "IF (FCS_WITH_TEST_SUITE AND NOT \"${_PYTHON3}\" STREQUAL " &
    "\"_PYTHON3-NOTFOUND\")"
  FreecellSolverSrcPatches* = [
    # Ask for the test boards' Python modules only with the test suite on
    # (see the header). The pattern matches one line of the 6.16.0
    # CMakeLists.txt.
    "sed -i 's/^" & FreecellSolverPythonModuleCheck & "$/" &
      FreecellSolverTestOnlyPythonModuleCheck & "/' src/CMakeLists.txt",
    # Configure the RPM spec file into the build tree, not beside the
    # sources (see the header). The pattern matches one line.
    r"sed -i 's|^\( *\)\${CMAKE_CURRENT_SOURCE_DIR}/" &
      r"\${CPACK_PACKAGE_NAME}\.spec$|\1${CMAKE_CURRENT_BINARY_DIR}/" &
      r"${CPACK_PACKAGE_NAME}.spec|' src/CMakeLists.txt",
    # Generate `fc-solve.txt`, the man page's AsciiDoc text, in the build
    # tree too. The pattern matches its three uses: the custom command's
    # output, the generator's `--output` and the target's dependency.
    r"sed -i 's|\${CMAKE_CURRENT_SOURCE_DIR}/\${_fc_solve_txt}|" &
      r"${CMAKE_CURRENT_BINARY_DIR}/${_fc_solve_txt}|g' src/CMakeLists.txt",
    # Run the configure-time call of the command-line table generator in
    # the build tree (see the header). The pattern matches one line.
    r"sed -i 's|^EXECUTE_PROCESS(COMMAND \${_cmd} " &
      r"RESULT_VARIABLE _retcode)$|EXECUTE_PROCESS(COMMAND ${_cmd} " &
      r"RESULT_VARIABLE _retcode WORKING_DIRECTORY " &
      "\"${CMAKE_CURRENT_BINARY_DIR}\")|' src/CMakeLists.txt",
    # Run the generator of `fc-solve.txt` with the Perl CMake found, as
    # upstream runs every other generator (see the header). The pattern
    # matches that rule's line alone: the test suite's and the benchmark's
    # rules also start `perl`, but name their script on the same line.
    "sed -i 's/^\\( *\\)COMMAND \"perl\"$/" &
      "\\1COMMAND \"${PERL_EXECUTABLE}\"/' src/CMakeLists.txt",
  ]

package freecellSolverSource:
  versions:
    "6.16.0":
      sourceRevision = FreecellSolverSourceRevision
      sourceUrl = FreecellSolverSourceUrl
      sourceRepository = FreecellSolverSourceRepository

  fetch:
    url: FreecellSolverSourceUrl
    sha256: FreecellSolverSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.15"
    "ninja >=1.10"
    "gcc >=11"
    ## The C code generators and CMake's check need the CPAN modules Moo,
    ## Path::Tiny and Template (see the header).
    "perl-with-modules"
    ## `patsolve/param.py`, run at configure time, standard library only.
    "python3 >=3.6"
    ## CMake stops if `gperf` is not on the PATH.
    "gperf >=3.0"
    "pkg-config"

  buildDeps:
    ## `find_package(Rinutils)`; without it, CMake tries a `git clone`.
    "rinutils >=0.10"
    ## The DBM solvers (`FCS_ENABLE_DBM_SOLVER`, on by default), where the
    ## compiler has no `__int128` (see the header).
    "gmp >=6.0"

  config:
    discard

  library `libfreecell-solver`:
    ## `libfreecell-solver.so.0`, `freecell-solver/*.h` and
    ## `libfreecell-solver.pc`, which KPatience looks up.
    discard

  executable `fc-solve`:
    discard

  build:
    setCurrentOwningPackageOverride("freecellSolverSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @FreecellSolverCmakeOptions,
        srcPatches = @FreecellSolverSrcPatches)
      discard pkg.library("libfreecell-solver")
      discard pkg.executable("fc-solve")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `dbm-fc-solver` and `depth-dbm-fc-solver` link libgmp where they use
    ## it (see the header).
    "gmp >=6.0"
