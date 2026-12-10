## flac 1.5.0 from source: the Free Lossless Audio Codec. Supplies the
## ``flac`` and ``metaflac`` command-line tools, ``libFLAC.so.14``,
## ``libFLAC++.so.11``, their headers and ``flac.pc`` / ``flac++.pc``.
## opus-tools reads FLAC input through libFLAC.
##
## Source: the upstream release tarball from downloads.xiph.org. It carries
## pre-built man pages, so no pandoc is needed.
##
## Digest: from upstream's published ``SHA256SUMS.txt`` in
## https://downloads.xiph.org/releases/flac/ ; the downloaded bytes match it,
## and so does Spack's ``flac`` 1.5.0 entry.
##
## Verification: built in the cloud sandbox (V2): a path-mode ``repro build``
## against the from-source libogg; ``flac --version`` and
## ``metaflac --version`` answer 1.5.0.
##
## Prior art: nixpkgs ``pkgs/by-name/fl/flac/package.nix`` (CMake, shared
## libraries, libogg) and Spack's ``flac`` (Autotools, ``libogg@1.1.2:``,
## no variants). This recipe follows nixpkgs' CMake build: the release
## tarball's Autotools build makes libFLAC++ through a static convenience
## archive of libFLAC, which its bundled libtool 2.4.7 refused to merge
## ("object name conflicts in archive") under the catalog's build. Neither
## exposes configuration options, so none is offered here. Ogg FLAC support
## is on, as in both, and ``find_package(Ogg REQUIRED)`` fails the build
## when libogg is missing instead of building without it. Doxygen API
## documentation, examples and tests are not built; the man pages are the
## pre-built ones in the tarball (no pandoc). nixpkgs' patch only keeps a
## test's output files. nixpkgs sets ``-O3 -funroll-loops``, upstream's
## Autotools default; CMake's Release build gives ``-O3 -DNDEBUG``, so
## ``CMAKE_C_FLAGS`` adds ``-funroll-loops`` to match. Libraries install
## under ``lib`` (``CMAKE_INSTALL_LIBDIR``), as in the catalog's Autotools
## recipes, not CMake's ``lib64`` default for ``/usr``.
##
## ``libFLAC++.so.11`` is built and installed with the rest of the tree,
## but is not registered as its own ``library`` artifact: a recipe
## identifier cannot spell ``libFLAC++``, and the CMake result has no alias
## for a library whose file name differs from its artifact name.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FlacVersion* = "1.5.0"
  FlacSourceUrl* =
    "https://downloads.xiph.org/releases/flac/flac-" & FlacVersion & ".tar.xz"
  FlacSourceSha256* =
    "f2c1c76592a82ffff8413ba3c4a1299b6c7ab06c734dee03fd88630485c2b920"
  FlacCacheVars* = @[
    "BUILD_SHARED_LIBS=ON",
    "BUILD_CXXLIBS=ON",
    "BUILD_PROGRAMS=ON",
    "BUILD_EXAMPLES=OFF",
    "BUILD_TESTING=OFF",
    "BUILD_DOCS=OFF",
    "INSTALL_MANPAGES=ON",
    "WITH_OGG=ON",
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_C_FLAGS=-funroll-loops",
    "CMAKE_INSTALL_LIBDIR=lib",
  ]

package flacSource:
  versions:
    "1.5.0":
      sourceRevision = FlacVersion
      sourceUrl = FlacSourceUrl
      sourceRepository = "https://github.com/xiph/flac.git"

  fetch:
    url: FlacSourceUrl
    sha256: FlacSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.12"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"

  buildDeps:
    ## Ogg FLAC: libFLAC reads and writes FLAC streams in an Ogg container.
    "libogg >=1.3"

  config:
    discard

  executable flac:
    ## ``flac``: encodes and decodes FLAC files.
    discard

  executable metaflac:
    ## ``metaflac``: edits FLAC metadata (tags, ReplayGain, pictures).
    discard

  library libFLAC:
    ## ``libFLAC.so.14``: the reference FLAC encoder and decoder.
    discard

  build:
    setCurrentOwningPackageOverride("flacSource")
    try:
      let pkg = cmake_package(srcDir = "./src", generator = "Ninja",
        cacheVars = FlacCacheVars)
      discard pkg.executable("flac")
      discard pkg.executable("metaflac")
      discard pkg.library("libFLAC")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libogg >=1.3"
