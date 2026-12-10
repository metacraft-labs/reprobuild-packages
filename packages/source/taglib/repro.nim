## TagLib built from its upstream release tarball.
##
## TagLib reads and writes audio metadata (ID3, Vorbis comments, APE, MP4,
## ASF, RIFF INFO, Matroska tags, ...) across most audio formats. Music
## players and taggers link it: `libtag.so.2` (C++) and `libtag_c.so.2`
## (its C binding), with `taglib.pc`, `taglib_c.pc` and `taglib-config`.
##
## Digest: upstream publishes no checksum. The SHA-256 below was computed
## over the bytes downloaded from https://taglib.org/releases/ (identical to
## the GitHub release asset); FreeBSD ports and Homebrew record the same
## SHA-256 for the same file, and Fedora the matching SHA-512.
##
## Build status: built in the cloud sandbox (V2) -- see the commit that
## records the run; until then, read this as not built.
##
## TagLib 2 needs the header-only utfcpp library. The release tarball
## vendors it under `3rdparty/utfcpp`, but upstream's CMake only falls back
## to that copy after searching the host, and the fallback then installs
## utfcpp's own headers and CMake package into TagLib's prefix. This recipe
## points the search at the vendored headers instead
## (`TaglibUtfcppPatch`) and turns off the CMake-package lookup, so the
## build never picks up a host copy and installs nothing but TagLib.
##
## Prior art: Nixpkgs `pkgs/by-name/ta/taglib/package.nix` (2.2.1, CMake,
## `buildInputs = [ zlib utf8cpp ]`, `BUILD_SHARED_LIBS` on unless static, no
## patches, no override arguments). Spack has no taglib package. This recipe
## builds the shared libraries (upstream's CMake default is static), uses
## the vendored utfcpp rather than a separate package (the catalog has
## none), and leaves the CppUnit test suite off, as Nixpkgs does. The
## `withZlib` configurable mirrors upstream's `WITH_ZLIB` (on, as Nixpkgs
## builds it).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TaglibVersion* = "2.3.2"
  TaglibSourceUrl* =
    "https://taglib.org/releases/taglib-" & TaglibVersion & ".tar.gz"
  TaglibSourceSha256* =
    "3ca2d8afaa7f1cf7f6ed10e511ebc368bfacd6dcaa3dbfa690b89e502e8963dc"
  TaglibSourceRepository* = "https://github.com/taglib/taglib"

  TaglibWithZlibConfigKey* = "package.taglibSource.withZlib"
    ## Key of the `withZlib` configurable in the `config:` block below.

  TaglibUtfcppPatch* =
    "sed -i 's|find_path(utf8cpp_INCLUDE_DIR NAMES utf8.h PATH_SUFFIXES utf8cpp|" &
      "find_path(utf8cpp_INCLUDE_DIR NAMES utf8.h PATHS " &
      "${CMAKE_CURRENT_SOURCE_DIR}/3rdparty/utfcpp/source NO_DEFAULT_PATH|' " &
      "src/CMakeLists.txt && " &
      "grep -q '3rdparty/utfcpp/source NO_DEFAULT_PATH' src/CMakeLists.txt && " &
      "[ -f src/3rdparty/utfcpp/source/utf8.h ]"
    ## Points upstream's utfcpp header search at the copy the tarball
    ## vendors, and fails the build if upstream's CMakeLists.txt no longer
    ## has the line this rewrites.

func taglibCmakeOptions*(withZlib: bool = true): seq[string] =
  @[
    "BUILD_SHARED_LIBS=ON",
    "BUILD_BINDINGS=ON",
    "BUILD_EXAMPLES=OFF",
    "BUILD_TESTING=OFF",
    "WITH_ZLIB=" & (if withZlib: "ON" else: "OFF"),
    "CMAKE_DISABLE_FIND_PACKAGE_utf8cpp=ON",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
  ]

proc taglibWithZlibRequested*(): bool =
  readConfigurable[bool](TaglibWithZlibConfigKey)

package taglibSource:
  versions:
    "2.3.2":
      sourceRevision = "v" & TaglibVersion
      sourceUrl = TaglibSourceUrl
      sourceRepository = TaglibSourceRepository

  fetch:
    url: TaglibSourceUrl
    sha256: TaglibSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # The vendored utfcpp's CMakeLists asks for 3.14; TagLib for 3.10.
    "cmake >=3.14"
    "ninja >=1.10"
    # C++17.
    "gcc >=11"
    # `TaglibUtfcppPatch`.
    "sed"
    "grep"

  buildDeps:
    # Compressed ID3v2 frames; `taglib.pc` names zlib in
    # `Requires.private` whether or not it is used.
    "zlib >=1.2"

  config:
    ## Decompress zlib-compressed ID3v2 frames. Upstream: `WITH_ZLIB`, on.
    withZlib: bool = true

  library libtag:
    ## `libtag.so.2`, the C++ headers under `include/taglib`, `taglib.pc`
    ## and `taglib-config`.
    discard

  library libtag_c:
    ## `libtag_c.so.2`, `tag_c.h` and `taglib_c.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("taglibSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = taglibCmakeOptions(taglibWithZlibRequested()),
        allowSourceWrites = true,
        srcPatches = @[TaglibUtfcppPatch])
      discard pkg.library("libtag")
      discard pkg.library("libtag_c")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib >=1.2"
