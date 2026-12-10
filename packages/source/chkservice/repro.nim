## `chkservice` from source: an ncurses tool for managing systemd units from
## the terminal. It realizes the `chkservice` interface in
## `packages/interfaces/chkservice`.
##
## ## What the version pins
##
## 0.3, the last release (tag `0.3`, commit ac0e878f, 2019-11-01). Upstream
## deleted its GitHub repository later, so the source is the copy Debian
## archived: `chkservice_0.3.orig.tar.gz` on snapshot.debian.org, a
## `git archive` of that commit under `chkservice-0.3/`. The SHA-256 below is
## the one Debian published in `chkservice_0.3-1.dsc` (`Checksums-Sha256`),
## and it matches the bytes downloaded from the URL. The unpacked tree's git
## tree id, 3876cbb3, is the tree of tag 0.3 as Software Heritage archived it,
## and its NAR hash is the one nixpkgs pinned for `fetchFromGitHub` of the
## tag.
##
## ## The build
##
## CMake, linking libsystemd (from the catalog's `systemd`) for sd-bus and
## ncurses. The source needs three changes, all applied by `srcPatches` and
## a cache variable before configure:
##
## * `ChkBus::getState` compares a `const char *` with 0 (`state < 0`), which
##   GCC 11 and later reject. Debian's 0.3-1.1 patch for #984010 removes
##   that check. nixpkgs instead turned it into `status < 0` (upstream PR
##   #38), which brings back a throw for every unit without a unit file, and
##   the unit list then fails with "Device or resource busy". So this recipe
##   follows Debian.
## * The top-level `cmake_minimum_required(VERSION 2.8)` is fatal on CMake
##   4. `CMAKE_POLICY_VERSION_MINIMUM=3.5` raises the policy floor, as the
##   sddm recipe and Arch's AUR package do.
## * Upstream finds ncurses with `pkg_check_modules(NCURSES ncurses)`. The
##   catalog's ncurses is the wide-character build with terminfo split out
##   (`libncursesw` and `libtinfow`) and installs no `.pc` files, so that
##   call is replaced with `find_path`/`find_library` lookups of
##   `curses.h`, `ncursesw` and `tinfow`. chkservice calls terminfo-level
##   functions, so it must link `tinfow` explicitly, as procps, less, nano
##   and vim do.
##
## The build type is Release, nixpkgs' CMake default, and the generator is
## Ninja, as in nixpkgs. Upstream's CMakeLists.txt replaces
## `CMAKE_CXX_FLAGS` with `-O2`, so flags passed through it do not reach the
## compiler (Release's `-O3 -DNDEBUG` does). The debug-only test suite is
## not built: it needs the Catch framework and a running systemd.
##
## ## Prior art and options
##
## nixpkgs `pkgs/tools/admin/chkservice/default.nix` (nixos-23.11, the last
## branch that had it; removed in 2024): cmake, ninja and pkg-config native,
## systemd and ncurses as build inputs, the `status < 0` patch, and format
## hardening disabled. Here the compiler gets no hardening flags (see
## above), so nothing needs disabling. Debian (0.3-1.1, removed in 2025):
## the getState patch, libsystemd-dev and libncurses-dev. Spack has no
## chkservice package. None of them exposes an option, and neither does
## this recipe.
##
## Known upstream bug, not patched here as nixpkgs and Debian did not:
## enabling or disabling a unit can fail with "Invalid argument" (Debian
## #988094), because unit names are passed as dangling `c_str()` pointers.
##
## Not built yet.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ChkserviceVersion* = "0.3"
  ChkserviceCommit* = "ac0e878fd61d0054399755062d972105d43943a4"
    ## Upstream's tag 0.3, recorded for provenance: the repository that
    ## held it is gone.
  ChkserviceTreeId* = "3876cbb30652164e13ea97ff9657445f90b0350e"
  ChkserviceRepository* = "https://github.com/linuxenko/chkservice"
  ChkserviceSourceUrl* =
    "https://snapshot.debian.org/archive/debian/20200103T030805Z/pool/" &
    "main/c/chkservice/chkservice_0.3.orig.tar.gz"
  ChkserviceSourceSha256* =
    "56037fd82be06d6115d0738439c23faa291d036ffe33fe590b484b045d6d180d"
  ChkserviceCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_POLICY_VERSION_MINIMUM=3.5",
  ]
  ChkserviceSrcPatches* = [
    # Debian 0.3-1.1, 0001-ChkBus-getState-remove-status-check-leading-to-FTBFS:
    # drop `if (state < 0) { throw std::string(errorMessage); }`.
    "sed -i '/if (state < 0) {/,+2d' src/src/chk-systemd.cpp",
    # The catalog's ncurses has no ncurses.pc: find the wide library, the
    # split terminfo library and the header directly.
    "sed -i 's|pkg_check_modules(NCURSES ncurses REQUIRED)|" &
      "find_path(NCURSES_INCLUDE_DIRS curses.h PATH_SUFFIXES ncursesw REQUIRED) " &
      "find_library(NCURSESW_LIBRARY ncursesw REQUIRED) " &
      "find_library(TINFOW_LIBRARY tinfow REQUIRED) " &
      "set(NCURSES_LIBRARIES ${NCURSESW_LIBRARY} ${TINFOW_LIBRARY})|' " &
      "src/CMakeLists.txt",
  ]

package chkserviceSource:
  versions:
    "0.3":
      sourceRevision = ChkserviceVersion
      sourceUrl = ChkserviceSourceUrl
      sourceRepository = ChkserviceRepository
  fetch:
    url: ChkserviceSourceUrl
    sha256: ChkserviceSourceSha256
    # The tarball's single top-level directory is `chkservice-0.3/`.
    extractStrip: 1
  nativeBuildDeps:
    # The ncurses lookups' `REQUIRED` keyword is new in CMake 3.18.
    "cmake >=3.18"
    "ninja >=1.10"
    "gcc >=11"
    # `find_package(PkgConfig)` and the libsystemd lookup.
    "pkg-config"
  buildDeps:
    # sd-bus; upstream documents libsystemd 222 or later.
    "systemd"
    "ncurses >=6.0"
  config:
    discard
  executable chkservice:
    discard
  build:
    setCurrentOwningPackageOverride("chkserviceSource")
    try:
      let pkg = cmake_package(srcDir = "./src", generator = "Ninja",
        cacheVars = @ChkserviceCacheVars, srcPatches = @ChkserviceSrcPatches)
      discard pkg.executable("chkservice")
    finally:
      clearCurrentOwningPackageOverride()
  runtimeDeps:
    # libsystemd.so.0, libncursesw.so.6 and libtinfow.so.6.
    "systemd"
    "ncurses >=6.0"
