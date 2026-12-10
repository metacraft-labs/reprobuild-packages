## cargo-edit -- cargo subcommands that edit a Rust project's manifest from
## the command line (killercup/cargo-edit): `cargo upgrade` raises
## dependency requirements, incompatible upgrades included, and
## `cargo set-version` bumps a package's version. Its older `cargo add` and
## `cargo rm` are cargo's own built-in commands now.
##
## ## Realizations
##
## * Nix: nixpkgs' `cargo-edit`, at the catalog's shared nixpkgs pin, so it
##   realizes the version that pin carries (0.13.8 at the time of writing).
##   Its declared executable is `cargo-upgrade`, the command the package is
##   installed for; `cargo-set-version` sits beside it.
## * No release archive: upstream publishes no binaries. Its release
##   workflow only creates the GitHub release and its notes, and the crate
##   carries no `cargo-binstall` metadata.
##
## The from-source recipe `packages/source/cargo-edit` builds 0.13.14 from
## its crates.io release.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package `cargo-edit`:
  provisioning:
    nixPackage "nixpkgs#cargo-edit", executablePath = "bin/cargo-upgrade",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
