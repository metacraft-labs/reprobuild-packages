## brotli built from the upstream tagged source.
##
## Brotli is the lossless compression format of HTTP `Content-Encoding: br`
## and of WOFF2 fonts; curl, freetype, libsoup3 and libjxl link its decoder
## and encoder libraries. Plain C, CMake.
##
## Source: upstream publishes no source tarball or checksum for v1.2.1 (its
## release assets are Windows binaries), so the fetch pins the GitHub tag
## archive. Its SHA-256 was computed over bytes downloaded from Fedora's
## lookaside cache (the file Fedora records by SHA-512 as
## `brotli-1.2.1.tar.gz`); it equals the digest Spack records for the same
## tag archive, and a local `git archive` of the tag piped through
## `gzip -n` reproduces it byte for byte.
##
## Build status: built in the cloud sandbox (V2).
##
## Options: `shared` mirrors Nixpkgs' `staticOnly` (inverted; upstream's
## `BUILD_SHARED_LIBS` defaults to on) and `withTools` upstream's
## `BROTLI_BUILD_TOOLS`, kept on as in Nixpkgs and Spack. Upstream's tests
## are switched off with `BROTLI_DISABLE_TESTS` (`BUILD_TESTING` alone does
## not); Nixpkgs runs them. Nixpkgs' one patch (upstream e230f474) only
## concerns LoongArch64 and IA-64 and is not carried.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BrotliVersion* = "1.2.1"
  BrotliSourceUrl* =
    "https://github.com/google/brotli/archive/refs/tags/v" & BrotliVersion &
      ".tar.gz"
  BrotliSourceHash* =
    "98d35d11a78dc453aebb7d10c3748f3f73ff78c8267c0dc697b8631f67bf7e8f"
  BrotliSourceRepository* = "https://github.com/google/brotli"
  BrotliBuildDir* = ".repro/build/brotli"
  BrotliFixedCacheVars* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "BROTLI_DISABLE_TESTS=ON",
    "BUILD_TESTING=OFF",
  ]
  BrotliNativeBuildDeps* = [
    "cmake >=3.15",
    "ninja >=1.10",
    "gcc >=11",
  ]

proc brotliCacheVars*(shared, withTools: bool): seq[string] =
  ## The CMake cache entries for the given recipe options.
  result = @BrotliFixedCacheVars
  result.add("BUILD_SHARED_LIBS=" & (if shared: "ON" else: "OFF"))
  result.add("BROTLI_BUILD_TOOLS=" & (if withTools: "ON" else: "OFF"))

package brotliSource:
  versions:
    "1.2.1":
      sourceRevision = "v" & BrotliVersion
      sourceUrl = BrotliSourceUrl
      sourceRepository = BrotliSourceRepository

  fetch:
    url: BrotliSourceUrl
    sha256: BrotliSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.15"
    "ninja >=1.10"
    "gcc >=11"

  config:
    ## Build shared libraries (Nixpkgs `staticOnly`, inverted).
    sharedLibs: bool = true
    ## Build the `brotli` command-line tool (`BROTLI_BUILD_TOOLS`).
    withTools: bool = true

  library libbrotlicommon:
    discard

  library libbrotlidec:
    discard

  library libbrotlienc:
    discard

  executable brotli:
    discard

  build:
    let sharedLibs = readConfigurable[bool]("package.brotliSource.sharedLibs")
    let withTools = readConfigurable[bool]("package.brotliSource.withTools")
    setCurrentOwningPackageOverride("brotliSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        buildDir = BrotliBuildDir,
        generator = "Ninja",
        cacheVars = brotliCacheVars(sharedLibs, withTools))
      discard pkg.library("libbrotlicommon")
      discard pkg.library("libbrotlidec")
      discard pkg.library("libbrotlienc")
      if withTools:
        discard pkg.executable("brotli")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
