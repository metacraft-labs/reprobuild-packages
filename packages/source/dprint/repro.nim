## `dprint` from source.
##
## Built in the cloud sandbox (V2): `repro build` of this directory with
## path-provisioned tools (cargo and rustc 1.97.0) fetched the crate from
## crates.io, compiled its 443-crate closure from the vendor manifest and
## installed `usr/bin/dprint`, whose `--version` prints `dprint 0.66.3`, and
## which formats a JSON sample with upstream's JSON plugin (0.28.3, from a
## local file pinned by its checksum) byte for byte as the release binary
## does. The fleet build (V3) has not run.
##
## ## Where the source comes from
##
## The `dprint` crate as crates.io publishes it, the same tree upstream tags
## as 0.66.3. Its SHA-256 is the `cksum` the crates.io index records for the
## crate, and matches the crate downloaded and hashed here (2026-12-10). The
## crate carries upstream's `Cargo.lock`, so `cargo build --locked` builds the
## closure upstream released.
##
## ## What the closure needs
##
## 443 crates, all from crates.io, pinned by `cargo-vendor.manifest` beside
## this file. The Wasm runtime is wasmtime with its Cranelift backend, all
## Rust; no LLVM is needed. Five crates compile C through the `cc` crate:
##
## * `ring` and wasmtime's own helper code;
## * `zstd-sys`, `bzip2-sys` and `lzma-sys`, which build the zstd, bzip2 and
##   xz sources they bundle.
##
## `bzip2-sys` and `lzma-sys` first ask `pkg-config` for a system library and
## link it dynamically when one is found. `BZIP2_NO_PKG_CONFIG` and
## `LZMA_API_STATIC` turn that probe off, so the binary does not depend on
## whichever libbz2 or liblzma the build host happens to have. Upstream's
## release workflow sets `LZMA_API_STATIC` for the same reason. `zstd-sys`
## uses its bundled copy unless asked otherwise.
##
## Rust 1.97 or newer: wasmtime 50 needs it. Upstream's `rust-toolchain.toml`
## names 1.97.1, which is the release the catalog's `rustc >=1.97` resolves to.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/dp/dprint/package.nix` at
## `addf7cf5f383a3101ecfba091b98d0a1263dc9b8` (0.50.2, the catalog's pinned
## nixpkgs) and at `f13cc2263db2091fb4650f8029eb334455cbde33` (0.65.0). Mirrored:
## a release build of the `dprint` package and its single `dprint` command.
## Not mirrored, each for the reason given:
##
## * `ZSTD_SYS_USE_PKG_CONFIG` with nixpkgs' zstd. This recipe keeps the zstd
##   sources the crate bundles, as upstream's own release builds do.
## * The wrapper that defaults `DPRINT_TLS_CA_STORE` to `system`. A recipe
##   here installs the program itself, not a wrapper, so dprint keeps its
##   upstream default (`mozilla,system`) for plugin downloads.
## * The shell completions and the test run. The crate does not ship the
##   test plugins the suite needs; nixpkgs builds from the GitHub tag for
##   that reason.
##
## Spack has no dprint package (spack-packages at
## `6421b5b7866b8e356568a1fa2b7f83634cb27cb6`).
##
## ## What the version pins
##
## 0.66.3, the same version `packages/interfaces/dprint` fetches as a release
## archive: an alternative realization of one package, not a second package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DprintVersion* = "0.66.3"
  DprintCrateUrl* =
    "https://static.crates.io/crates/dprint/dprint-" & DprintVersion &
    ".crate"
  DprintCrateSha256* =
    "1f64e0697c29005456174e37476fee1c0dd14c7c5841ce9af65b342618458e69"
  ## Build-script switches that keep the compressors' C libraries bundled.
  DprintBuildEnv* = @[
    ("BZIP2_NO_PKG_CONFIG", "1"),
    ("LZMA_API_STATIC", "1"),
  ]

package dprintSource:
  versions:
    "0.66.3":
      sourceRevision = DprintVersion
      sourceUrl = DprintCrateUrl
      sourceRepository = "https://github.com/dprint/dprint.git"

  fetch:
    url: DprintCrateUrl
    sha256: DprintCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain.
    "cargo >=1.97"
    "rustc >=1.97"
    when not defined(windows):
      # `ring`, wasmtime's helpers and the three bundled compressors compile
      # C through the `cc` crate. On the msvc target `cc` resolves `cl.exe`
      # from the ambient MSVC environment, so this entry would be an unused
      # install there; on gnu and darwin targets it is the compiler `cc`
      # actually runs.
      "gcc >=11"

  config:
    discard

  executable dprint:
    discard

  build:
    setCurrentOwningPackageOverride("dprintSource")
    try:
      let pkg = cargo_package(extraEnv = DprintBuildEnv)
      discard pkg.executable("dprint")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
