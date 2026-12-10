## srgn — from-source realization of the `srgn` package.
##
## Source: the 0.14.4 crate from crates.io, which carries the release's
## `Cargo.lock`. The SHA-256 below is the checksum crates.io publishes for
## the crate in its registry index; the crate downloaded from
## static.crates.io hashes to the same value. `cargo-vendor.manifest` pins
## every registry crate of that lockfile (all from crates.io, none from git)
## for the offline `cargo build --locked`.
##
## Status: not built.
##
## srgn 0.14.4 declares `rust-version = "1.99.0"`, so the toolchain floor
## below is 1.99. Its tree-sitter grammars are C sources compiled through
## the `cc` crate, which is why a C compiler is declared beside the Rust
## toolchain.
##
## Prior art: Nixpkgs `pkgs/by-name/sr/srgn/package.nix` builds the crate
## with its default features (`all`: the German-umlaut and symbol actions)
## and no build flags; so does this recipe. Its post-install shell
## completions are not generated here. Spack has no srgn package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SrgnVersion* = "0.14.4"
  SrgnCrateUrl* =
    "https://static.crates.io/crates/srgn/srgn-" & SrgnVersion & ".crate"
  SrgnCrateSha256* =
    "08b1f9835ffa7a124609b52d8377e122d05bd4c1247e09f4623b573fdc359eb6"

package srgnSource:

  versions:
    "0.14.4":
      sourceRevision = "srgn-v0.14.4"
      sourceUrl = SrgnCrateUrl
      sourceRepository = "https://github.com/alexpovel/srgn.git"

  fetch:
    url: SrgnCrateUrl
    sha256: SrgnCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # `rust-version = "1.99.0"` in the crate's Cargo.toml.
    "cargo >=1.99"
    "rustc >=1.99"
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
