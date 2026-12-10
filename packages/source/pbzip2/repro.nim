## pbzip2, the parallel bzip2 compressor, built from the upstream release
## source distribution.
##
## Release: pbzip2 1.1.13 (2015-12-17), the latest release.
## Digest: upstream publishes an MD5 (`.../pbzip2-1.1.13.tar.gz/+md5`) and a
## detached GPG signature (`.../pbzip2-1.1.13.tar.gz.asc`, key
## F3D9 9FF0 F0AA 96A6 59AD 61A9 D332 F1B0 9A0D 9836), but no SHA-256. The
## SHA-256 is of bytes downloaded for this recipe from `Pbzip2SourceUrl`;
## those bytes match upstream's MD5 and verify against its signature, and
## the digest equals the one Nixpkgs, Spack and Arch pin.
## Build: built in the cloud sandbox (V2) on 2026-12-10, after the bzip2
## recipe, with `repro build packages/source/pbzip2 --tool-provisioning=path
## --tool-provisioning-for=bzip2=from-source` (reprobuild 0.2.38, GCC
## 15.2.0, glibc 2.42): path mode takes a library only from an environment
## prefix, so `libbz2` comes from this catalog's recipe. The binary links
## that `libbz2.so.1.0`, reports v1.1.13, and round trips through `pbzcat`
## and `pbunzip2` are byte-identical.
##
## pbzip2 ships a plain Makefile and no configure script. Its `CXXFLAGS =`
## and `LDFLAGS =` assignments ignore the environment, so the recipe passes
## no compiler flags at all: the bzip2 headers and `libbz2` reach the
## compiler through the include and library search paths of the catalog's
## bzip2, and the Makefile's own flags (`-O2`, `-pthread`, 64-bit file
## offsets) stay intact. `make install` copies `pbzip2` and links `pbunzip2`
## and `pbzcat` to it; the binary picks its mode from the name it was run
## as.
##
## Prior art: Nixpkgs `pkgs/by-name/pb/pbzip2/package.nix` (bzip2,
## `PREFIX`, the `"PRIuMAX"` spacing fix, and FreeBSD's patches for libc++
## 19) and Spack's `pbzip2` package (bzip2 with `+shared`, include and
## library flags edited into the Makefile). The recipe takes the PRIuMAX fix,
## which makes the format strings valid C++11 for every compiler. It does not
## take the libc++ patches: the catalog builds C++ with GCC's libstdc++,
## which keeps the generic `std::char_traits` those patches work around.
## Neither Nixpkgs nor Spack exposes an option, so the recipe declares none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Pbzip2Version* = "1.1.13"
  Pbzip2SourceUrl* =
    "https://launchpad.net/pbzip2/1.1/1.1.13/+download/pbzip2-1.1.13.tar.gz"
  Pbzip2SourceSha256* =
    "8fd13eaaa266f7ee91f85c1ea97c86d9c9cc985969db9059cdebcb1e1b7bdbe6"
  Pbzip2SourceRepository* = "https://code.launchpad.net/pbzip2"
  Pbzip2MakeVars* = ["PREFIX=/usr"]
  Pbzip2PriumaxFix* =
    "sed -i 's/\"PRIuMAX\"/\" PRIuMAX \"/g' src/pbzip2.cpp"
    ## Idempotent: once spaced, the pattern no longer matches.
  Pbzip2LibraryDeps* = ["bzip2 >=1.0"]
  Pbzip2Commands* = ["pbzip2", "pbunzip2", "pbzcat"]

package pbzip2Source:
  versions:
    "1.1.13":
      sourceRevision = Pbzip2Version
      sourceUrl = Pbzip2SourceUrl
      sourceRepository = Pbzip2SourceRepository

  fetch:
    url: Pbzip2SourceUrl
    sha256: Pbzip2SourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # C++ compiler and the upstream Makefile's driver.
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
    # The PRIuMAX source fix.
    "sed"
    # The Makefile's install rule and artifact staging.
    "cp"
    "ln"
    "chmod"
    "patchelf"

  buildDeps:
    # libbz2 and bzlib.h.
    "bzip2 >=1.0"

  config:
    discard

  executable pbzip2:
    discard

  executable pbunzip2:
    discard

  executable pbzcat:
    discard

  build:
    setCurrentOwningPackageOverride("pbzip2Source")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @Pbzip2MakeVars,
        skipConfigure = true,
        srcPatches = @[Pbzip2PriumaxFix])
      for command in Pbzip2Commands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The binary links libbz2.so.1.0.
    "bzip2 >=1.0"
