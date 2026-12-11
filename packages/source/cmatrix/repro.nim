## cmatrix built from the upstream v2.0 release.
##
## cmatrix draws the scrolling "Matrix" character rain in a terminal with
## ncurses.
##
## ## Source and digest
##
## Upstream tags v2.0 but publishes no source tarball of its own that a
## build can use: its one release asset is an archive of a configured
## working tree (objects, a prebuilt binary and a `.git` directory). The
## fetch reads Debian's copy of the v2.0 tag archive, `cmatrix_2.0.orig.tar.gz`,
## which is GitHub's `git archive` of the tag (its pax header names the tag
## commit, adfdf1656f23e5ab3b52c7d7edf91249a4477e8d). Upstream publishes no
## checksum; the SHA-256 below is of bytes downloaded from Debian for this
## recipe, and equals the value Debian's `cmatrix_2.0-6.dsc` records.
##
## Built in the cloud sandbox (V2): `repro build` in path mode against the
## catalog's `ncurses` built from source. The binary links `libncursesw`
## and `libtinfow` and draws the rain in a terminal.
##
## ## Build
##
## The CMake build. Nixpkgs runs the autotools build instead (with
## `autoreconfHook`, since the tag ships no `configure`); this recipe uses
## CMake so that the build needs neither autoconf nor automake, and adjusts
## `CMakeLists.txt` with `sed` to match what the autotools build produces
## against ncurses:
##
## * The catalog's ncurses is the wide-character build with a separate
##   terminfo library (`libncursesw`, `libtinfow`, headers directly under
##   `include/`). CMake's FindCurses looks for `libncurses`, or with
##   `CURSES_NEED_WIDE` for an `ncursesw/` header directory, and finds
##   neither. The `find_package(Curses)` call is replaced by linking
##   `ncursesw` and `tinfow`, which the search paths of the `ncurses` build
##   dependency resolve.
## * The autotools build defines `HAVE_USE_DEFAULT_COLORS`,
##   `HAVE_RESIZETERM` and `HAVE_WRESIZE` after probing ncurses; the CMake
##   build never probes them, which loses the transparent background and
##   window resizing. ncurses 6 has all three, so they are defined here.
##
## `cmake_minimum_required(VERSION 2.8)` is older than CMake 4 accepts, so
## `CMAKE_POLICY_VERSION_MINIMUM=3.5` is set, as Arch does. `cmatrix -V`
## prints the compile date and time; `SOURCE_DATE_EPOCH` pins them to the
## v2.0 commit time (2019-03-27 14:36:28 UTC) so the binary does not depend
## on when it was built. The console and X11 fonts are installed only when
## their directories already exist under the install prefix, which they do
## not in a fresh staging tree, and the CMake build installs no man page.
##
## Prior art: Nixpkgs `pkgs/by-name/cm/cmatrix/package.nix` (autotools,
## `buildInputs = [ ncurses ]`, no options). Spack does not package cmatrix.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CmatrixVersion* = "2.0"
  CmatrixTag* = "v" & CmatrixVersion
  CmatrixRepository* = "https://github.com/abishekvashok/cmatrix"
  CmatrixSourceUrl* =
    "https://deb.debian.org/debian/pool/main/c/cmatrix/cmatrix_" &
      CmatrixVersion & ".orig.tar.gz"
  CmatrixSourceSha256* =
    "ad93ba39acd383696ab6a9ebbed1259ecf2d3cf9f49d6b97038c66f80749e99a"
  CmatrixBuildDir* = ".repro/build/cmatrix"
  ## The v2.0 commit time, for `__DATE__` and `__TIME__` in `cmatrix -V`.
  CmatrixSourceDateEpoch* = "1553697388"
  CmatrixCmakeOptions* = ["CMAKE_POLICY_VERSION_MINIMUM=3.5"]
  ## Link the catalog's wide ncurses directly and define the ncurses
  ## features the autotools build would detect.
  CmatrixCursesPatch* =
    "sed -i" &
      " -e '/^Set(CURSES_NEED_NCURSES TRUE)$/d'" &
      " -e '/^find_package(Curses)$/d'" &
      " -e '/^include_directories(${CURSES_INCLUDE_DIR})$/d'" &
      " -e 's/^target_link_libraries(cmatrix ${CURSES_LIBRARIES})$/" &
      "target_link_libraries(cmatrix ncursesw tinfow)/'" &
      " -e 's/^add_definitions(-DHAVE_NCURSES_H)$/" &
      "add_definitions(-DHAVE_NCURSES_H -DHAVE_USE_DEFAULT_COLORS" &
      " -DHAVE_RESIZETERM -DHAVE_WRESIZE)/'" &
      " src/CMakeLists.txt"
  CmatrixNativeBuildDeps* = [
    "cmake >=3.5",
    "ninja",
    "gcc >=11",
    "sed",
  ]

package cmatrixSource:
  versions:
    "2.0":
      sourceRevision = CmatrixTag
      sourceUrl = CmatrixSourceUrl
      sourceRepository = CmatrixRepository

  fetch:
    url: CmatrixSourceUrl
    sha256: CmatrixSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.5"
    "ninja"
    "gcc >=11"
    ## Applies the `CMakeLists.txt` adjustment described above.
    "sed"

  buildDeps:
    ## `libncursesw` and `libtinfow`, and `ncurses.h`.
    "ncurses"

  config:
    discard

  executable cmatrix:
    discard

  build:
    setCurrentOwningPackageOverride("cmatrixSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = CmatrixBuildDir,
        generator = "Ninja",
        cacheVars = @CmatrixCmakeOptions,
        extraEnv = @[("SOURCE_DATE_EPOCH", CmatrixSourceDateEpoch)],
        srcPatches = @[CmatrixCursesPatch])
      discard pkg.executable("cmatrix")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses"
