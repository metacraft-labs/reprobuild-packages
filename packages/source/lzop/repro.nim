## lzop built from the upstream release source distribution.
##
## Release: lzop 1.04 (2017-08-10), the latest stable release.
## Digest: the SHA-256 upstream publishes next to the download link on
## https://www.lzop.org/ ("source code (386 kB, SHA256: 7e72b62a...)"). The
## bytes downloaded from `LzopSourceUrl` match it.
## Build: built in the cloud sandbox (V2) on 2026-12-10, after the lzo
## recipe, with `repro build packages/source/lzop --tool-provisioning=path
## --tool-provisioning-for=lzo=from-source` (reprobuild 0.2.38, GCC 15.2.0,
## glibc 2.42): path mode takes a library only from an environment prefix,
## so LZO comes from this catalog's recipe. `lzop --version` reports 1.04,
## and a compress and decompress round trip is byte-identical.
##
## Prior art: Nixpkgs `pkgs/by-name/lz/lzop/package.nix` builds the shipped
## Autoconf configure against lzo; Spack's `lzop` package builds the CMake
## file instead, which needs pkg-config and, under CMake 4, a policy
## override. This recipe follows Nixpkgs. configure finds LZO through the
## compiler's search paths (`lzo/lzoconf.h` and `-llzo2`; it has no
## `--with-lzo` option) and requires LZO 2.0 or later. Neither Nixpkgs nor
## Spack offers a build option for lzop, so the recipe declares none.
##
## `src/help.c` stamps `__DATE__` and `__TIME__` into the binary.
## `SOURCE_DATE_EPOCH`, pinned to the release date, keeps two builds of the
## same source byte-identical.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LzopVersion* = "1.04"
  LzopSourceUrl* = "https://www.lzop.org/download/lzop-1.04.tar.gz"
  LzopSourceSha256* =
    "7e72b62a8a60aff5200a047eea0773a8fb205caf7acbe1774d95147f305a2f41"
  LzopSourceRepository* = "https://www.lzop.org/"
    ## Upstream keeps no public version control; the homepage publishes the
    ## release and its checksum.
  LzopSourceDateEpoch* = "1502323200"
    ## 2017-08-10T00:00:00Z, the release date.
  LzopConfigureOptions* = ["--disable-dependency-tracking"]
  LzopLibraryDeps* = ["lzo >=2.0"]

package lzopSource:
  versions:
    "1.04":
      sourceRevision = LzopVersion
      sourceUrl = LzopSourceUrl
      sourceRepository = LzopSourceRepository

  fetch:
    url: LzopSourceUrl
    sha256: LzopSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes.
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # liblzo2 and the `lzo/` headers.
    "lzo >=2.0"

  config:
    discard

  executable lzop:
    discard

  build:
    setCurrentOwningPackageOverride("lzopSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LzopConfigureOptions,
        extraEnv = @[("SOURCE_DATE_EPOCH", LzopSourceDateEpoch)])
      discard pkg.executable("lzop")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The binary links liblzo2.so.2.
    "lzo >=2.0"
