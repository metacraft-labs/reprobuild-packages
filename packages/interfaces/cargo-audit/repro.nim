## cargo-audit -- audits a Rust project's `Cargo.lock`, and compiled Rust
## binaries, for crates with security advisories in the RustSec advisory
## database (rustsec/rustsec). Run as `cargo audit`.
##
## ## Realizations
##
## * Nix: nixpkgs' `cargo-audit`, at the catalog's shared nixpkgs pin, so it
##   realizes the version that pin carries (0.21.2 at the time of writing),
##   not necessarily the one below.
## * Linux x86_64: upstream's release archive for 0.23.0 (release tag
##   `cargo-audit/v0.23.0` of the rustsec repository),
##   `cargo-audit-x86_64-unknown-linux-musl-v0.23.0.tgz`, a static musl
##   build of the default features. It holds `cargo-audit` beside the
##   changelog, licences and README under
##   `cargo-audit-x86_64-unknown-linux-musl-v0.23.0/`, which
##   `stripComponents = 1` removes. The `.tgz` is a gzip tarball. Upstream
##   also publishes a glibc build; the static one runs whatever the host's
##   libc, as the other Linux release archives in this catalog do.
##
## Only the Linux x86_64 archive is pinned: it is the platform the everyday
## Linux desktop needs. The from-source recipe `packages/source/cargo-audit`
## builds the same version from its crates.io release.
##
## Upstream publishes no checksum or signature for its release assets (its
## release workflow writes none). The SHA-256 below was computed over the
## archive downloaded on 2026-12-10; two downloads gave the same digest. The
## arm declares its `version`, because the engine offers an arm without one
## to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CargoAuditVersion = "0.23.0"
  CargoAuditBase =
    "https://github.com/rustsec/rustsec/releases/download/cargo-audit/v" &
    CargoAuditVersion & "/cargo-audit-"

package `cargo-audit`:
  provisioning:
    nixPackage "nixpkgs#cargo-audit", executablePath = "bin/cargo-audit",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CargoAuditBase & "x86_64-unknown-linux-musl-v" &
        CargoAuditVersion & ".tgz",
      sha256 = "4f01c74ed84b2dffd0b1d37012a62cdf2a92c96e25bdf8eec7fcc0d4d3eb7811",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "cargo-audit",
      packageId = "cargo-audit@" & CargoAuditVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cargo-audit@" & CargoAuditVersion &
        ":linux-x86_64:sha256:4f01c74ed84b2dffd0b1d37012a62cdf2a92c96e25bdf8eec7fcc0d4d3eb7811",
      version = CargoAuditVersion
