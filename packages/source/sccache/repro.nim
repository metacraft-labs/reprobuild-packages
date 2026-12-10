## sccache 0.21.0 built from its published crate.
##
## sccache is a ccache-like compilation cache for C, C++ and Rust.
##
## Source: the `sccache` crate on crates.io, which is upstream's `v0.21.0`
## tag. The SHA-256 below is the checksum the crates.io index publishes for
## the crate; we computed the same over the downloaded bytes. The vendored
## dependency closure in `cargo-vendor.manifest` is the crate's own
## `Cargo.lock`, every entry pinned by the checksum that lock file records.
##
## Features: none (`--no-default-features`), which leaves the local disk
## cache, compiled in unconditionally. Upstream's default enables every
## remote backend (S3, Redis, GCS, Azure, GitHub Actions, WebDAV, OSS, COS,
## memcached) and the distributed-compilation client; all but Redis and
## memcached pull in an HTTP stack with aws-lc-sys. nixpkgs and Spack build
## the default features. Neither the `distributed` flag of nixpkgs nor
## Spack's `dist-server` variant is mirrored here: the server needs OpenSSL,
## and a configurable cannot add a dependency. The two C build scripts left,
## zstd-sys and blake3, need only a C compiler.
##
## Status: built in the cloud sandbox (V2); smoke-tested by compiling a file
## twice through a local-disk server, the second time a cache hit.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SccacheVersion* = "0.21.0"
  SccacheCrateUrl* =
    "https://static.crates.io/crates/sccache/sccache-" & SccacheVersion &
    ".crate"
  SccacheCrateSha256* =
    "f8c8beac42122890043ba20c1ec26cbbf38c59e3bda1734c24aeee3153f4621f"
  SccacheSourceRepository* = "https://github.com/mozilla/sccache"

package sccacheSource:
  versions:
    "0.21.0":
      sourceRevision = "v0.21.0"
      sourceUrl = SccacheCrateUrl
      sourceRepository = SccacheSourceRepository

  fetch:
    url: SccacheCrateUrl
    sha256: SccacheCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. 1.91 is the crate's `rust-version`.
    "cargo >=1.91"
    "rustc >=1.91"
    when not defined(windows):
      # `zstd-sys` and `blake3` compile C and assembly through the `cc`
      # crate. On the msvc target `cc` resolves `cl.exe` from the ambient
      # MSVC environment instead.
      "gcc >=11"

  config:
    discard

  executable sccache:
    discard

  build:
    setCurrentOwningPackageOverride("sccacheSource")
    try:
      let pkg = cargo_package(noDefaultFeatures = true)
      discard pkg.executable("sccache")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
