## opus 1.6.1 from source: the Opus interactive speech and audio codec
## (libopus), royalty-free and standardized as RFC 6716.
##
## Supplies ``libopus.so.0``, the ``<opus/opus*.h>`` headers and
## ``opus.pc`` (``Cflags: -I${includedir}/opus``). opusfile, libopusenc
## and opus-tools build against it.
##
## Source: the upstream release tarball from downloads.xiph.org. Unlike a
## git tag archive, it already carries the DNN model data (``dnn/*_data.c``),
## so the build downloads nothing else.
##
## Digest: from upstream's published ``SHA256SUMS.txt`` in
## https://downloads.xiph.org/releases/opus/ ; the downloaded bytes match it.
##
## Verification: built in the cloud sandbox (V2): a path-mode ``repro build``;
## ``pkg-config --modversion opus`` answers 1.6.1, and a program linked
## against the built library creates an encoder.
##
## Prior art: nixpkgs ``pkgs/by-name/li/libopus/package.nix`` (Meson, from
## the git tag plus a separate model download) and Spack's ``opus``
## (Autotools, release tarball, no variants). This recipe follows Spack's
## build system on the release tarball, and offers the nixpkgs override
## arguments as configurables with the nixpkgs defaults:
##
## * ``fixedPoint`` (nixpkgs ``fixedPoint``, default off):
##   ``--enable-fixed-point`` for targets without a fast FPU.
## * ``customModes`` (nixpkgs ``withCustomModes``, default on):
##   ``--enable-custom-modes``, the non-Opus frame sizes and sample rates
##   (44.1 kHz, 2^n frames) that some consumers expect.
## * ``intrinsics`` (nixpkgs ``withIntrinsics``, default on for x86 and
##   ARM): SIMD intrinsics with run-time CPU detection. Off passes
##   ``--disable-intrinsics --disable-rtcd``.
##
## nixpkgs' ``withAsm`` is not mirrored: Opus has hand-written assembly only
## for 32-bit ARM, which this catalog does not target. Documentation
## (Doxygen) and the demo and test programs are not built.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpusVersion* = "1.6.1"
  OpusSourceUrl* =
    "https://downloads.xiph.org/releases/opus/opus-" & OpusVersion & ".tar.gz"
  OpusSourceSha256* =
    "6ffcb593207be92584df15b32466ed64bbec99109f007c82205f0194572411a1"
  OpusFixedPointConfigKey* = "package.opusSource.fixedPoint"
  OpusCustomModesConfigKey* = "package.opusSource.customModes"
  OpusIntrinsicsConfigKey* = "package.opusSource.intrinsics"

proc opusConfigureOptions*(fixedPoint: bool = false; customModes: bool = true;
                           intrinsics: bool = true): seq[string] =
  ## The ``configure`` arguments for one choice of the configurables.
  result = @[
    "--disable-static",
    "--disable-doc",
    "--disable-extra-programs",
  ]
  if fixedPoint:
    result.add("--enable-fixed-point")
  if customModes:
    result.add("--enable-custom-modes")
  if not intrinsics:
    result.add("--disable-intrinsics")
    result.add("--disable-rtcd")

package opusSource:
  versions:
    "1.6.1":
      sourceRevision = "v" & OpusVersion
      sourceUrl = OpusSourceUrl
      sourceRepository = "https://gitlab.xiph.org/xiph/opus.git"

  fetch:
    url: OpusSourceUrl
    sha256: OpusSourceSha256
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

  config:
    ## Build the fixed-point implementation (``--enable-fixed-point``).
    fixedPoint: bool = false
    ## Build the Opus custom modes (``--enable-custom-modes``).
    customModes: bool = true
    ## Use SIMD intrinsics with run-time CPU detection.
    intrinsics: bool = true

  library libOpus:
    ## ``libopus.so.0``: the Opus encoder and decoder.
    discard

  build:
    setCurrentOwningPackageOverride("opusSource")
    try:
      let opts = opusConfigureOptions(
        fixedPoint = readConfigurable[bool](OpusFixedPointConfigKey),
        customModes = readConfigurable[bool](OpusCustomModesConfigKey),
        intrinsics = readConfigurable[bool](OpusIntrinsicsConfigKey))
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts)
      discard pkg.library("libOpus")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
