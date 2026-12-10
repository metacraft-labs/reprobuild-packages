## libcue built from its upstream tagged source.
##
## libcue parses CUE sheets, the track index that accompanies a whole-disc
## rip (`album.flac` + `album.cue`). Music players and taggers link it to
## split such an image into tracks. It installs `libcue.so.2`, `libcue.h`
## and `libcue.pc`.
##
## Upstream publishes tags but no release assets, so the fetch pins the
## GitHub tag archive. Digest: upstream publishes none. The SHA-256 below
## was computed over the bytes of that archive as Fedora mirrors it in its
## lookaside cache for `libcue-2.4.4.tar.gz`; they match the SHA-512 Fedora
## records in its `sources` file, and the uncompressed tar is identical to
## `git archive --prefix=libcue-2.4.4/ v2.4.4` of the upstream repository
## (tag commit f08d4ecfbe3c18f1478cae9f74e946731a963de6).
##
## Build status: not built (this sandbox cannot download GitHub tag
## archives).
##
## Prior art: Nixpkgs `pkgs/by-name/li/libcue/package.nix` (2.3.0, CMake,
## `cmake bison flex`, no patches, no override arguments; its `postPatch`
## raises `cmake_minimum_required`, which 2.4.x already does). Spack has no
## libcue package. Like Nixpkgs, Arch and Fedora, this recipe builds the
## shared library: upstream's CMake default is static only. The project
## declares C++ (only its fuzzer uses it), so a C++ compiler is needed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibcueVersion* = "2.4.4"
  LibcueSourceUrl* =
    "https://github.com/lipnitsk/libcue/archive/refs/tags/v" & LibcueVersion &
      ".tar.gz"
  LibcueSourceSha256* =
    "d972a35ef525c2d8aacc6d8dd47ac9379d9abf8166cdae93b2e385f287476918"
  LibcueSourceRepository* = "https://github.com/lipnitsk/libcue"
  LibcueCmakeOptions* = [
    "BUILD_SHARED_LIBS=ON",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
  ]

package libcueSource:
  versions:
    "2.4.4":
      sourceRevision = "v" & LibcueVersion
      sourceUrl = LibcueSourceUrl
      sourceRepository = LibcueSourceRepository

  fetch:
    url: LibcueSourceUrl
    sha256: LibcueSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.10"
    "ninja >=1.10"
    # C and C++: `project(libcue C CXX)`.
    "gcc >=11"
    # The CUE grammar is generated at build time from `cue_parser.y` and
    # `cue_scanner.l`; upstream asks for bison 2.4 and flex 2.5.35.
    "bison >=3.0"
    "flex >=2.6"

  config:
    discard

  library libcue:
    ## `libcue.so.2`, `include/libcue.h` and `libcue.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libcueSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @LibcueCmakeOptions)
      discard pkg.library("libcue")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
