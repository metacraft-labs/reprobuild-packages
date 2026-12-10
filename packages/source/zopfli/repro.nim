## zopfli built from its upstream release.
##
## Zopfli compresses to deflate, zlib and gzip at a higher ratio than zlib's
## best level, much more slowly; any inflater decodes the output. One CMake
## build gives the `zopfli` command, `zopflipng` (lossless PNG recompression),
## `libzopfli` and `libzopflipng`, with `zopfli.h` and `zopflipng_lib.h`.
##
## Source: upstream publishes no release asset, only the `zopfli-1.0.3` tag,
## whose GitHub archive Spack pins by the SHA-256 below. GitHub's archive
## endpoint did not answer from the environment this recipe was written in,
## so the fetch takes Debian's `zopfli_1.0.3.orig.tar.gz`: the SHA-256 of the
## bytes downloaded from it (2026-12-10) equals the digest Spack records for
## the tag archive, so it is the same tarball. `sourceUrl` keeps the tag
## archive as the canonical location.
##
## Built in the cloud sandbox (V2): `repro build packages/source/zopfli
## --tool-provisioning=path`, then a gzip and zlib round trip through
## `zopfli` (it has no `--version`).
##
## Prior art and options:
##
## * nixpkgs `pkgs/by-name/zo/zopfli/package.nix` (1.0.3) builds with
##   `BUILD_SHARED_LIBS=ON` and `CMAKE_BUILD_WITH_INSTALL_RPATH=ON`, and
##   raises `cmake_minimum_required` from 2.8.11 to 3.10 so CMake 4 accepts
##   the project. This recipe passes the same two cache entries and gets the
##   same effect as the patch from `CMAKE_POLICY_VERSION_MINIMUM=3.10`,
##   without editing the source. nixpkgs also copies every header of
##   `src/zopfli` into its `dev` output; this recipe installs upstream's two
##   public headers only.
## * Spack `repos/spack_repo/builtin/packages/zopfli/package.py` (1.0.3) has
##   one variant, `shared` (default off), mapped to `ZOPFLI_BUILD_SHARED`.
##
## The `shared` option below is that switch. It defaults to on, as nixpkgs
## builds it, so other recipes can link `libzopfli.so`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ZopfliVersion* = "1.0.3"
  ZopfliSourceRepository* = "https://github.com/google/zopfli"
  ZopfliTagArchiveUrl* =
    ZopfliSourceRepository & "/archive/refs/tags/zopfli-" & ZopfliVersion &
      ".tar.gz"
  ZopfliSourceUrl* =
    "https://deb.debian.org/debian/pool/main/z/zopfli/zopfli_" &
      ZopfliVersion & ".orig.tar.gz"
  ZopfliSourceHash* =
    "e955a7739f71af37ef3349c4fa141c648e8775bceb2195be07e86f8e638814bd"
  ZopfliSharedKey* = "package.zopfliSource.shared"
  ZopfliSharedDefault* = true

proc zopfliCacheVars*(shared = ZopfliSharedDefault): seq[string] =
  result = @[
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BUILD_SHARED_LIBS=" & (if shared: "ON" else: "OFF"),
    "CMAKE_BUILD_WITH_INSTALL_RPATH=ON",
    # CMake 4 refuses a project whose cmake_minimum_required is below 3.5.
    "CMAKE_POLICY_VERSION_MINIMUM=3.10",
  ]

package zopfliSource:
  versions:
    "1.0.3":
      sourceRevision = "zopfli-" & ZopfliVersion
      sourceUrl = ZopfliTagArchiveUrl
      sourceRepository = ZopfliSourceRepository

  fetch:
    url: ZopfliSourceUrl
    sha256: ZopfliSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.16"
    "ninja >=1.10"
    ## C for zopfli, C++ for zopflipng and its bundled lodepng.
    "gcc >=11"
    ## The install mirror points the commands at the libraries beside them.
    "patchelf"

  config:
    ## Build `libzopfli` and `libzopflipng` as shared libraries (on, as
    ## nixpkgs) or static archives (Spack's default).
    shared: bool = true

  executable zopfli:
    ## `bin/zopfli`, deflate / zlib / gzip output.
    discard

  executable zopflipng:
    ## `bin/zopflipng`, lossless PNG recompression.
    discard

  library libzopfli:
    ## `libzopfli` and `include/zopfli.h`.
    discard

  library libzopflipng:
    ## `libzopflipng` and `include/zopflipng_lib.h`.
    discard

  build:
    setCurrentOwningPackageOverride("zopfliSource")
    try:
      let shared = readConfigurable[bool](ZopfliSharedKey, ZopfliSharedDefault)
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = zopfliCacheVars(shared))
      discard pkg.executable("zopfli")
      discard pkg.executable("zopflipng")
      discard pkg.library("libzopfli")
      discard pkg.library("libzopflipng")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
