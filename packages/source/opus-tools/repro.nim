## opus-tools 0.2 from source: the Opus command-line tools ``opusenc``,
## ``opusdec`` and ``opusinfo``, for encoding, decoding and inspecting Ogg
## Opus files.
##
## Source: the upstream release tarball from downloads.xiph.org.
##
## Digest: from upstream's published ``SHA256SUMS.txt`` in
## https://downloads.xiph.org/releases/opus/ ; the downloaded bytes match it.
##
## Verification: built in the cloud sandbox (V2): a path-mode ``repro build``
## against the from-source libogg, opus, opusfile, libopusenc and flac;
## ``opusenc --version`` answers ``opusenc opus-tools 0.2 (using libopus
## 1.6.1)``, and a FLAC file encodes to Opus and decodes back.
##
## Prior art: nixpkgs ``pkgs/by-name/op/opus-tools/package.nix`` (Autotools
## with autoreconf from the git tag; libogg, flac, opusfile, libopusenc and
## libao). Spack has no opus-tools package. The release tarball already
## carries ``configure``. libao is not declared: opus-tools 0.2's configure
## never probes for it (``opusdec`` writes files or plays through its own
## OSS/sndio backends), so nixpkgs' input is unused. libpcap, which only
## adds packet-capture input to the uninstalled ``opusrtp`` tool, is not
## declared either.
##
## Two upstream choices are fixed rather than offered:
##
## * ``--enable-sse`` stays off (upstream's default). It only adds ``-msse``,
##   which every x86_64 compiler already assumes.
## * sndio output in ``opusdec`` is off. Upstream has no switch for it: its
##   configure links libsndio whenever one is in the build environment. The
##   recipe answers that probe with ``ac_cv_lib_sndio_sio_open=no``, so the
##   result does not depend on the host, and ``opusdec`` plays through OSS.
##
## Configurable (nixpkgs has none; this mirrors upstream's switch):
##
## * ``flac`` (default on, as nixpkgs builds it with flac): FLAC input in
##   ``opusenc``. Off passes ``--without-flac``.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpusToolsVersion* = "0.2"
  OpusToolsSourceUrl* =
    "https://downloads.xiph.org/releases/opus/opus-tools-" &
    OpusToolsVersion & ".tar.gz"
  OpusToolsSourceSha256* =
    "b4e56cb00d3e509acfba9a9b627ffd8273b876b4e2408642259f6da28fa0ff86"
  OpusToolsFlacConfigKey* = "package.opusToolsSource.flac"
  ## Answers configure's libsndio probe, which has no switch of its own.
  OpusToolsNoSndio* = "ac_cv_lib_sndio_sio_open=no"

proc opusToolsConfigureOptions*(flac: bool = true): seq[string] =
  ## The ``configure`` arguments for one choice of the configurable.
  result = @[OpusToolsNoSndio]
  if not flac:
    result.add("--without-flac")

package opusToolsSource:
  versions:
    "0.2":
      sourceRevision = "v" & OpusToolsVersion
      sourceUrl = OpusToolsSourceUrl
      sourceRepository = "https://gitlab.xiph.org/xiph/opus-tools.git"

  fetch:
    url: OpusToolsSourceUrl
    sha256: OpusToolsSourceSha256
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
    "libogg >=1.3"
    "opus >=1.1"
    "opusfile >=0.5"
    "libopusenc >=0.2"
    ## FLAC input in opusenc (``flac`` on).
    "flac >=1.1.3"

  config:
    ## FLAC input in opusenc.
    flac: bool = true

  executable opusenc:
    ## ``opusenc``: encodes WAV, AIFF, FLAC or raw PCM to Ogg Opus.
    discard

  executable opusdec:
    ## ``opusdec``: decodes Ogg Opus to WAV or raw PCM.
    discard

  executable opusinfo:
    ## ``opusinfo``: prints an Ogg Opus file's headers and checks it.
    discard

  build:
    setCurrentOwningPackageOverride("opusToolsSource")
    try:
      let opts = opusToolsConfigureOptions(
        flac = readConfigurable[bool](OpusToolsFlacConfigKey))
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts)
      discard pkg.executable("opusenc")
      discard pkg.executable("opusdec")
      discard pkg.executable("opusinfo")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libogg >=1.3"
    "opus >=1.1"
    "opusfile >=0.5"
    "libopusenc >=0.2"
    "flac >=1.1.3"
