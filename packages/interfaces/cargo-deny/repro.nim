## cargo-deny -- checks a Rust project's dependency graph against its
## policy: licences, security advisories, banned or duplicate crates and
## allowed sources (EmbarkStudios/cargo-deny). Run as `cargo deny`.
##
## ## Realizations
##
## * Nix: nixpkgs' `cargo-deny`, at the catalog's shared nixpkgs pin, so it
##   realizes the version that pin carries (0.18.6 at the time of writing),
##   not necessarily the one below.
## * Linux x86_64: upstream's release archive for 0.22.3,
##   `cargo-deny-0.22.3-x86_64-unknown-linux-musl.tar.gz`, a static musl
##   build. It holds `cargo-deny`, its two licences and the README under
##   `cargo-deny-0.22.3-x86_64-unknown-linux-musl/`, which
##   `stripComponents = 1` removes.
##
## Only the Linux x86_64 archive is pinned: it is the platform the everyday
## Linux desktop needs. The from-source recipe `packages/source/cargo-deny`
## builds the same version from its crates.io release.
##
## The SHA-256 below is the one upstream publishes beside the archive
## (`<asset>.sha256`), and the archive downloaded on 2026-12-10 hashes to
## it. The arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CargoDenyVersion = "0.22.3"
  CargoDenyBase =
    "https://github.com/EmbarkStudios/cargo-deny/releases/download/" &
    CargoDenyVersion & "/cargo-deny-" & CargoDenyVersion & "-"

package `cargo-deny`:
  provisioning:
    nixPackage "nixpkgs#cargo-deny", executablePath = "bin/cargo-deny",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CargoDenyBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "f035cdae94653ba549241b4ef9e442b35649e9f7f5c1ee462381571763a9ff8c",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "cargo-deny",
      packageId = "cargo-deny@" & CargoDenyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cargo-deny@" & CargoDenyVersion &
        ":linux-x86_64:sha256:f035cdae94653ba549241b4ef9e442b35649e9f7f5c1ee462381571763a9ff8c",
      version = CargoDenyVersion
