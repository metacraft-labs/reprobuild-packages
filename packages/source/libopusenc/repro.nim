## libopusenc 0.3 from source: the library for encoding ``.opus`` files and
## live streams. Supplies ``libopusenc.so.0``, ``<opus/opusenc.h>`` and
## ``libopusenc.pc``. opus-tools' ``opusenc`` encodes through it.
##
## Source: the upstream release tarball from downloads.xiph.org.
##
## Digest: from upstream's 0.3 release announcement on opus-codec.org
## (``/release/dev/2026/01/03/libopusenc-0_3.html``), which publishes the
## SHA-256 of ``libopusenc-0.3.tar.gz``; the downloaded bytes match it.
## Upstream's ``SHA256SUMS.txt`` does not list 0.3.
##
## Verification: built in the cloud sandbox (V2): a path-mode ``repro build``
## against the from-source opus; ``pkg-config --modversion libopusenc``
## answers 0.3.
##
## Prior art: nixpkgs ``pkgs/by-name/li/libopusenc/package.nix`` (Autotools
## with autoreconf from the git tag, libopus, pkg-config). The release
## tarball already carries ``configure`` and its version, so neither
## autoreconf nor the ``package_version`` file nixpkgs writes is needed.
## Spack has no libopusenc package. Neither exposes configuration options,
## so none is offered here. Examples, documentation and static libraries
## are not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibopusencVersion* = "0.3"
  LibopusencSourceUrl* =
    "https://downloads.xiph.org/releases/opus/libopusenc-" &
    LibopusencVersion & ".tar.gz"
  LibopusencSourceSha256* =
    "f616d3aff9b2034547894ccb8ab56c36cf1a4acb0d922c5d7119f97bbe58642c"
  LibopusencConfigureOptions* = @[
    "--disable-static",
    "--disable-examples",
    "--disable-doc",
  ]

package libopusencSource:
  versions:
    "0.3":
      sourceRevision = "v" & LibopusencVersion
      sourceUrl = LibopusencSourceUrl
      sourceRepository = "https://gitlab.xiph.org/xiph/libopusenc.git"

  fetch:
    url: LibopusencSourceUrl
    sha256: LibopusencSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "autoconf"
    "automake"
    "libtool"
    "make"
    "gcc >=11"
    "pkg-config"

  buildDeps:
    "opus >=1.1"

  config:
    discard

  library libOpusenc:
    ## ``libopusenc.so.0``: writes Ogg Opus files and streams.
    discard

  build:
    setCurrentOwningPackageOverride("libopusencSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = LibopusencConfigureOptions)
      discard pkg.library("libOpusenc")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## ``libopusenc.pc`` lists ``opus`` under ``Requires.private``.
    "opus >=1.1"
