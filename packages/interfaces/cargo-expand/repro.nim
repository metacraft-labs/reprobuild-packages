## cargo-expand -- prints a crate's source after macro and `#[derive]`
## expansion, through `rustc -Zunpretty=expanded` (dtolnay/cargo-expand).
## Run as `cargo expand`.
##
## ## Realizations
##
## * Nix: nixpkgs' `cargo-expand`, at the catalog's shared nixpkgs pin, so
##   it realizes the version that pin carries (1.0.118 at the time of
##   writing).
##
## Upstream publishes no binaries: its releases are crates.io publishes and
## git tags, with no release archives and no `cargo binstall` metadata, so
## there is no release-archive arm. The from-source recipe
## `packages/source/cargo-expand` builds the latest release, 1.0.130, from
## crates.io.
##
## The command drives the cargo and rustc it finds at run time (it sets
## `RUSTC_BOOTSTRAP=1` for the nightly-only flag itself, so a stable
## toolchain serves), and runs rustfmt only when asked to.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `cargo-expand`:
  provisioning:
    nixPackage "nixpkgs#cargo-expand", executablePath = "bin/cargo-expand",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
