## opusfile 0.12 from source: the high-level API for decoding and seeking in
## ``.opus`` files. Supplies ``libopusfile.so.0`` (files and memory),
## ``libopusurl.so.0`` (HTTP and HTTPS streams), their header
## ``<opus/opusfile.h>`` and ``opusfile.pc`` / ``opusurl.pc``. opus-tools'
## ``opusdec`` and ``opusinfo`` decode through it.
##
## Source: the upstream release tarball from downloads.xiph.org.
##
## Digest: from upstream's published ``SHA256SUMS.txt`` in
## https://downloads.xiph.org/releases/opus/ ; the downloaded bytes match it.
##
## Verification: built in the cloud sandbox (V2): a path-mode ``repro build``
## against the from-source libogg, opus and openssl; ``pkg-config
## --modversion opusfile opusurl`` answers 0.12, and ``libopusurl`` links
## libssl and libcrypto.
##
## Fix: 0.12 is the latest release and predates upstream commit 0a4cd796
## ("Propagate allocation failure from ogg_sync_buffer", CVE-2022-47021),
## which nixpkgs applies as a patch. ``OpusfileAllocationFix`` makes the same
## two-line change with ``sed``, refuses to build unless both lines are in
## place, and leaves an already fixed tree alone.
##
## Prior art: nixpkgs ``pkgs/by-name/op/opusfile/package.nix`` (Autotools,
## openssl + libogg, libopus propagated, ``--disable-examples``). Spack has
## no opusfile package. nixpkgs' ``include-multistream.patch`` is not
## applied: it rewrites ``<opus_multistream.h>`` as
## ``<opus/opus_multistream.h>``, which only matters to a consumer that does
## not take ``opus.pc``'s ``-I${includedir}/opus``; ``opusfile.pc`` lists
## ``opus`` under ``Requires.private``, which pkg-config also follows for
## ``--cflags``, so pkg-config consumers get that flag. nixpkgs' Windows
## certificate-store patch does not apply to Linux.
##
## Configurable (nixpkgs has none; this mirrors upstream's switch):
##
## * ``http`` (default on, as nixpkgs builds it with openssl): HTTP and
##   HTTPS streaming in ``libopusurl``. Off passes ``--disable-http``;
##   ``libopusurl`` is still installed, without network support.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpusfileVersion* = "0.12"
  OpusfileSourceUrl* =
    "https://downloads.xiph.org/releases/opus/opusfile-" & OpusfileVersion &
    ".tar.gz"
  OpusfileSourceSha256* =
    "118d8601c12dd6a44f52423e68ca9083cc9f2bfe72da7a8c1acb22a80ae3550b"
  OpusfileHttpConfigKey* = "package.opusfileSource.http"
  ## Upstream commit 0a4cd796 (CVE-2022-47021), applied in the recipe root.
  OpusfileAllocationFix* = """f=src/src/opusfile.c; if ! grep -q 'buffer==NULL))return OP_EFAULT' "$f"; then sed -i -e '/^  buffer=(unsigned char \*)ogg_sync_buffer(&_of->oy,_nbytes);$/a\  if(OP_UNLIKELY(buffer==NULL))return OP_EFAULT;' -e '/^    buffer=ogg_sync_buffer(&_of->oy,(long)_initial_bytes);$/a\    if(OP_UNLIKELY(buffer==NULL))return OP_EFAULT;' "$f"; fi; test "$(grep -c 'buffer==NULL))return OP_EFAULT' "$f")" = 2"""

proc opusfileConfigureOptions*(http: bool = true): seq[string] =
  ## The ``configure`` arguments for one choice of the configurable.
  result = @[
    "--disable-static",
    "--disable-examples",
    "--disable-doc",
  ]
  if not http:
    result.add("--disable-http")

package opusfileSource:
  versions:
    "0.12":
      sourceRevision = "v" & OpusfileVersion
      sourceUrl = OpusfileSourceUrl
      sourceRepository = "https://gitlab.xiph.org/xiph/opusfile.git"

  fetch:
    url: OpusfileSourceUrl
    sha256: OpusfileSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "grep"
    "sed"
    "autoconf"
    "automake"
    "libtool"
    "make"
    "gcc >=11"
    "pkg-config"

  buildDeps:
    "libogg >=1.3"
    "opus >=1.0.1"
    ## HTTPS streaming in libopusurl (``http`` on).
    "openssl"

  config:
    ## HTTP and HTTPS streaming in libopusurl.
    http: bool = true

  library libOpusfile:
    ## ``libopusfile.so.0``: decoding and seeking in Ogg Opus files.
    discard

  library libOpusurl:
    ## ``libopusurl.so.0``: opens ``http://`` and ``https://`` streams.
    discard

  build:
    setCurrentOwningPackageOverride("opusfileSource")
    try:
      let opts = opusfileConfigureOptions(
        http = readConfigurable[bool](OpusfileHttpConfigKey))
      let pkg = autotools_package(srcDir = "./src", configureOptions = opts,
        srcPatches = @[OpusfileAllocationFix])
      discard pkg.library("libOpusfile")
      discard pkg.library("libOpusurl")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## ``opusfile.pc`` lists ``ogg`` and ``opus`` under ``Requires.private``;
    ## ``opusurl.pc`` lists openssl there.
    "libogg >=1.3"
    "opus >=1.0.1"
    "openssl"
