## onefetch, the repository summary for the terminal, built from its
## crates.io release.
##
## Source: `onefetch-3.3.0.crate`, the latest stable release (tag 3.3.0).
## Its SHA-256 is the checksum crates.io publishes for the release, and the
## bytes downloaded from static.crates.io match it. The crate carries
## upstream's `Cargo.lock`. Not built yet.
##
## The closure, 429 crates, is pinned in `cargo-vendor.manifest` beside this
## file, generated from that lockfile with `tools/cargo_vendor_manifest.nim`;
## every digest is the one the lockfile records. Nixpkgs does the same with
## `cargoHash`.
##
## Git access is `gix`, pure Rust, built with upstream's feature set
## (`max-performance` over `zlib-rs`); 3.x has no libgit2 feature left, so
## there is no option to turn off. The one C component is `zstd-sys`, which
## `askalono` (licence detection) pulls in and which compiles the zstd
## sources it bundles through the `cc` crate, so `gcc` is declared beside
## `rustc` and `cargo`. Nixpkgs links its own `zstd` instead
## (`ZSTD_SYS_USE_PKG_CONFIG`) and also lists `cmake`, which this version's
## closure no longer uses (no crate in the lockfile runs CMake). The build
## declares no `pkg-config`, so the bundled zstd is the one linked: the same
## as upstream's own release binaries. The crate's MSRV is 1.88.
##
## Options: none. The crate declares no Cargo features, Nixpkgs exposes no
## override, and Spack has no onefetch package. onefetch reads repositories
## itself, so it needs no `git` at run time.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OnefetchVersion* = "3.3.0"
  OnefetchSourceRepository* = "https://github.com/o2sh/onefetch"
  OnefetchCrateUrl* = "https://static.crates.io/crates/onefetch/onefetch-" &
    OnefetchVersion & ".crate"
  OnefetchCrateSha256* =
    "14d334be4b5125ede369a5aecb9399f9b64b324de6e1a357de76a3b0c5c14857"
  OnefetchCrateCount* = 429
    ## Lines in `cargo-vendor.manifest`: every crates.io package of the
    ## crate's `Cargo.lock` except `onefetch` itself.
  OnefetchNativeBuildDeps* = [
    "cargo >=1.88",
    "rustc >=1.88",
    "gcc >=11",
  ]

package onefetchSource:
  versions:
    "3.3.0":
      sourceRevision = OnefetchVersion
      sourceUrl = OnefetchCrateUrl
      sourceRepository = OnefetchSourceRepository & ".git"

  fetch:
    url: OnefetchCrateUrl
    sha256: OnefetchCrateSha256
    # A `.crate` wraps its tree in one `onefetch-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "cargo >=1.88"
    "rustc >=1.88"
    # `zstd-sys` compiles its bundled zstd through the `cc` crate, and
    # rustc links the executable through `cc` from PATH.
    "gcc >=11"

  config:
    discard

  executable onefetch:
    discard

  build:
    setCurrentOwningPackageOverride("onefetchSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("onefetch")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
