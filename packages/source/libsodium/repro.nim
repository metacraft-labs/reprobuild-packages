## libsodium built from upstream's release tarball.
##
## libsodium is the portable NaCl-derived cryptography library: authenticated
## public-key and secret-key encryption, signatures, hashing, key exchange
## and password hashing behind one small, misuse-resistant API. bupstash
## links it through pkg-config, which is why the catalog builds it.
##
## ## What the version pins
##
## 1.0.22, upstream's latest point release. The tarball is the release file
## on download.libsodium.org. Upstream publishes signatures but no checksums;
## the SHA-256 below was computed over the tarball downloaded here, and it is
## the hash Spack pins for 1.0.22. Built in the cloud sandbox (V2): a
## path-mode `repro` build, whose `libsodium.pc` reports 1.0.22.
##
## ## Configuration
##
## The tarball ships a generated `configure`. The recipe keeps upstream's
## defaults -- in particular the full API, not `--enable-minimal`, which
## leaves out functions bupstash calls -- and adds only `--disable-static`.
## That is what nixpkgs (pkgs/by-name/li/libsodium) builds on Linux: no
## configure flags of its own beyond stdenv's `--disable-static`, and no
## feature switches; it builds a snapshot of upstream's `stable` branch with
## autoreconf, where this recipe takes the 1.0.22 release tarball. Spack
## (libsodium/package.py) has no variants and builds the same tarball, so
## there are no options to mirror in `config:`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibsodiumVersion* = "1.0.22"
  LibsodiumSourceUrl* =
    "https://download.libsodium.org/libsodium/releases/libsodium-" &
      LibsodiumVersion & ".tar.gz"
  LibsodiumSourceHash* =
    "adbdd8f16149e81ac6078a03aca6fc03b592b89ef7b5ed83841c086191be3349"
  LibsodiumSourceRepository* = "https://github.com/jedisct1/libsodium"
  LibsodiumConfigureOptions* = [
    "--disable-static",
  ]
  LibsodiumNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "grep",
  ]

package libsodiumSource:
  versions:
    "1.0.22":
      sourceRevision = LibsodiumVersion & "-RELEASE"
      sourceUrl = LibsodiumSourceUrl
      sourceRepository = LibsodiumSourceRepository

  fetch:
    url: LibsodiumSourceUrl
    sha256: LibsodiumSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The generated configure and libtool script.
    "awk"
    "sed"
    "grep"

  config:
    discard

  library libSodium:
    ## `libsodium.so.26`, its headers under `include/sodium` and
    ## `libsodium.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libsodiumSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibsodiumConfigureOptions)
      discard pkg.library("libSodium")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
