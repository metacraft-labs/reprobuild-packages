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
## Verification: not built.
##
## Prior art: nixpkgs ``pkgs/by-name/fl/flac/package.nix`` (CMake, shared
## libraries, libogg) and Spack's ``flac`` (Autotools, ``libogg@1.1.2:``,
## no variants). This recipe follows Spack's build system, which the
## release tarball supports alongside CMake, so that all five Xiph codec
## recipes share one shape. Neither exposes configuration options, so none
## is offered here. Ogg FLAC support is on, as in both: a post-configure
## check fails the build when ``configure`` did not find libogg, instead of
## quietly building without it (upstream's probe only warns). Doxygen API
## documentation, examples and static libraries are not built, and the
## version string comes from the tarball rather than from any surrounding
## git checkout (``--disable-version-from-git``). nixpkgs' patch only keeps
## a test's output files and does not apply to an installed build.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FlacVersion* = "1.5.0"
  FlacSourceUrl* =
    "https://downloads.xiph.org/releases/flac/flac-" & FlacVersion & ".tar.xz"
  FlacSourceSha256* =
    "f2c1c76592a82ffff8413ba3c4a1299b6c7ab06c734dee03fd88630485c2b920"
  FlacConfigureOptions* = @[
    "--disable-static",
    "--disable-doxygen-docs",
    "--disable-examples",
    "--disable-version-from-git",
  ]
  ## Runs in the build directory after ``configure``: Ogg FLAC is required.
  FlacRequireOgg* = "grep -q '^#define FLAC__HAS_OGG 1' config.h"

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
    "awk"
    "diff"
    "grep"
    "autoconf"
    "automake"
    "libtool"
    "make"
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
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = FlacConfigureOptions,
        postConfigureCommands = @[FlacRequireOgg])
      discard pkg.executable("flac")
      discard pkg.executable("metaflac")
      discard pkg.library("libFLAC")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libogg >=1.3"
