## bacon -- a background Rust code checker (Canop/bacon). It watches a Cargo
## project and re-runs `cargo check`, `clippy`, the tests or any job of its
## `bacon.toml` whenever a source file changes, keeping the newest
## diagnostics on screen.
##
## ## Realizations
##
## * Nix: `nixpkgs#bacon` at the catalog's canonical nixpkgs pin.
## * Linux x86_64: upstream's release zip, `bacon_<version>.zip`, which holds
##   the build of every target upstream releases under a directory named
##   after its triple. The arm runs the static
##   `x86_64-unknown-linux-musl/bacon`, so it runs whatever the host's libc.
##   Upstream publishes no checksum file for the zip: its SHA-256 below was
##   computed over the zip downloaded from the GitHub release on 2026-12-10.
## * From source: `packages/source/bacon` builds the same version.
##
## Every archive arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  BaconVersion = "3.26.0"
  BaconZip = "https://github.com/Canop/bacon/releases/download/v" &
    BaconVersion & "/bacon_" & BaconVersion & ".zip"

package bacon:
  provisioning:
    nixPackage "nixpkgs#bacon", executablePath = "bin/bacon",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = BaconZip,
      sha256 = "a23260e9f23f63b2363830f15c685da4032477d55258d9e646c39f9680f3f75a",
      archiveType = "zip",
      executablePath = "x86_64-unknown-linux-musl/bacon",
      packageId = "bacon@" & BaconVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:bacon@" & BaconVersion &
        ":linux-x86_64:sha256:a23260e9f23f63b2363830f15c685da4032477d55258d9e646c39f9680f3f75a",
      version = BaconVersion
