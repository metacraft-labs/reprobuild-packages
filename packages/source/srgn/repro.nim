## srgn — from-source realization of the `srgn` package.
##
## Source: the 0.14.2 crate from crates.io, which carries the release's
## `Cargo.lock`. The SHA-256 below is the checksum crates.io publishes for
## the crate in its registry index; the crate downloaded from
## static.crates.io hashes to the same value. `cargo-vendor.manifest` pins
## every registry crate of that lockfile (all from crates.io, none from git)
## for the offline `cargo build --locked`.
##
## Status: built with the engine on x86_64 Linux (`repro build
## packages/source/srgn`, the catalog's Rust 1.94.0 release archives and
## GCC from PATH); the binary reports `srgn 0.14.2` and rewrites a Python
## comment through its `--python comments` scope. It links only libc and
## libgcc_s.
##
## Version: 0.14.2 is the newest srgn release the catalog's Rust toolchain
## builds. srgn 0.14.3 and 0.14.4 raise `rust-version` to 1.99.0, and the
## catalog's newest rustc is 1.97.1. Those two releases add a formatting
## fix, the normalization of leading-zero capture references and the Rust
## test/non-test scopes; neither carries a security fix. Move to the newest
## release once the catalog has rustc 1.99.
##
## Advisories in the locked closure (upstream's `Cargo.lock`, linked into
## the binary): serde_json 1.0.140 (RUSTSEC-2026-0649, RUSTSEC-2026-0650,
## RUSTSEC-2026-0659), rustix 1.0.7 (RUSTSEC-2026-0486), anyhow 1.0.100
## (RUSTSEC-2026-0190), crossbeam-epoch 0.9.18 (RUSTSEC-2026-0204), and the
## unmaintained-crate notices adler 1.0.2 (RUSTSEC-2025-0056) and humantime
## 2.1.0 (RUSTSEC-2026-0542). rand 0.9.2 (RUSTSEC-2026-0097) is a
## dev-dependency: it is vendored but not linked. The 0.14.4 lock clears all
## but the serde_json and rustix entries.
##
## srgn 0.14.2 declares `rust-version = "1.85.0"` (edition 2024), so the
## toolchain floor below is 1.85. Its tree-sitter grammars are C sources
## compiled through the `cc` crate, which is why a C compiler is declared
## beside the Rust toolchain.
##
## Prior art: Nixpkgs `pkgs/by-name/sr/srgn/package.nix` builds the crate
## with its default features (`all`: the German-umlaut and symbol actions)
## and no build flags; so does this recipe. Nixpkgs master packages 0.14.4,
## which its newer Rust builds (the catalog's canonical nixpkgs pin has
## 0.14.1). Its post-install shell completions are not
## generated here. Spack has no srgn package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SrgnVersion* = "0.14.2"
  SrgnCrateUrl* =
    "https://static.crates.io/crates/srgn/srgn-" & SrgnVersion & ".crate"
  SrgnCrateSha256* =
    "4a743c4fa59f2ea92cf78714ba44310f981c442f7ed54ee0c1b22392028ddb48"

package srgnSource:

  versions:
    "0.14.2":
      sourceRevision = "srgn-v0.14.2"
      sourceUrl = SrgnCrateUrl
      sourceRepository = "https://github.com/alexpovel/srgn.git"

  fetch:
    url: SrgnCrateUrl
    sha256: SrgnCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # `rust-version = "1.85.0"` in the crate's Cargo.toml.
    "cargo >=1.85"
    "rustc >=1.85"
    when not defined(windows):
      # The tree-sitter grammars are C, compiled through the `cc` crate.
      "gcc >=11"

  config:
    discard

  executable srgn:
    discard

  build:
    setCurrentOwningPackageOverride("srgnSource")
    try:
      let pkg = cargo_package()
      discard pkg.executable("srgn")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
