## cppcheck 2.22.0 built from its upstream release archive.
##
## cppcheck is the C/C++ static analyser. Only the command-line tool is
## built; the Qt GUI is off.
##
## Source: the release archive upstream publishes on SourceForge. The
## SHA-256 below was computed over bytes we downloaded from that URL;
## upstream publishes no SHA-256 of its own. The bytes match the SHA-1 and
## MD5 SourceForge publishes for the file, and they are identical to the
## GitHub tag archive, for which Spack records the same SHA-256 and Fedora
## the matching SHA-512.
##
## Build: CMake, Release, with the bundled tinyxml2 and the match compiler
## (a Python build step that turns token-pattern matches into C++; nixpkgs,
## Spack and Fedora all enable it). The executable is static against its own
## libraries; upstream installs none of them.
##
## Data files: cppcheck needs `cfg/std.cfg` and reads `platforms/` and
## `addons/` on request. It looks for them next to its executable (resolved
## through `/proc/self/exe`) before the compiled-in FILESDIR. CMake would
## otherwise bake the absolute install prefix into FILESDIR, which here is a
## path inside the build tree. So FILESDIR is configured empty and one
## source patch installs the data next to the executable, under `bin/`, the
## same layout as the build tree and upstream's Windows package. nixpkgs and
## Spack instead bake their final install prefix into FILESDIR; this
## package's install location is not known at build time.
##
## Options: Spack's one variant, `rules` (PCRE-based `--rule` checks, off by
## default), is not offered as a configurable: turning it on needs PCRE1,
## and a configurable cannot add a dependency. The build uses Spack's
## default, which is also what nixpkgs and Fedora build.
##
## Not built here: `tools/dmake` (it rewrites the source tree's Makefiles),
## the tests and the man page. `cppcheck-htmlreport`, which upstream installs
## beside `cppcheck`, needs Python's pygments, which the catalog does not
## package yet.
##
## Status: built in the cloud sandbox (V2); smoke-tested by finding an out-of-
## bounds index in a known-bad file, with `std.cfg` loaded from beside the
## executable.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CppcheckVersion* = "2.22.0"
  CppcheckSourceUrl* =
    "https://downloads.sourceforge.net/project/cppcheck/cppcheck/2.22/" &
      "cppcheck-" & CppcheckVersion & ".tar.gz"
  CppcheckSourceHash* =
    "d74945deb2d50393430e07596b766f8a779512c7f60dac2a30ea64e059ece57b"
  CppcheckSourceRepository* = "https://github.com/cppcheck-opensource/cppcheck"
  CppcheckCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "BUILD_CLI=ON",
    "BUILD_GUI=OFF",
    "BUILD_TESTING=OFF",
    "BUILD_MANPAGE=OFF",
    # Upstream installs no libraries, so a shared build would install an
    # executable whose libraries are missing.
    "BUILD_SHARED_LIBS=OFF",
    "USE_BUNDLED_TINYXML2=ON",
    "USE_MATCHCOMPILER=On",
    # "Auto" would pick up a Boost found on the build host.
    "USE_BOOST=Off",
    # PCRE-based `--rule` support (Spack's `rules` variant, off by default).
    "HAVE_RULES=OFF",
    # `run-dmake` rewrites Makefiles and project files in the source tree.
    "DISABLE_DMAKE=ON",
    # No compiled-in data directory: the data is installed next to the
    # executable, where cppcheck looks first.
    "FILESDIR=",
  ]
  CppcheckDataNextToExecutablePatch* =
    "sed -i 's|DESTINATION \\${FILESDIR_INSTALL}/|" &
      "DESTINATION ${CMAKE_INSTALL_BINDIR}/|' src/cli/CMakeLists.txt"
  CppcheckNativeBuildDeps* = [
    "cmake >=3.22",
    "ninja >=1.10",
    "gcc >=11",
    "python3 >=3.7",
    "sed",
  ]

package cppcheckSource:
  versions:
    "2.22.0":
      sourceRevision = CppcheckVersion
      sourceUrl = CppcheckSourceUrl
      sourceRepository = CppcheckSourceRepository

  fetch:
    url: CppcheckSourceUrl
    sha256: CppcheckSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.22"
    "ninja >=1.10"
    ## C++11; upstream's floor is GCC 5.1.
    "gcc >=11"
    ## The match compiler, `tools/matchcompiler.py`, runs at build time.
    ## Without a Python CMake silently builds without it.
    "python3 >=3.7"
    ## Applies the install-destination patch.
    "sed"

  buildDeps:
    discard

  config:
    discard

  executable cppcheck:
    discard

  build:
    setCurrentOwningPackageOverride("cppcheckSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @CppcheckCacheVars,
        srcPatches = @[CppcheckDataNextToExecutablePatch])
      discard pkg.executable("cppcheck")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
