## cargo-machete -- finds the dependencies a Rust project declares in its
## manifests but never uses (bnjbvr/cargo-machete). Run as `cargo machete`.
##
## ## Realizations
##
## * Nix: nixpkgs' `cargo-machete`, at the catalog's shared nixpkgs pin, so
##   it realizes the version that pin carries (0.9.1 at the time of
##   writing), not necessarily the one below.
## * Linux x86_64: upstream's release archive for 0.10.1,
##   `cargo-machete-v0.10.1-x86_64-unknown-linux-musl.tar.gz`, a static
##   musl build. It holds `cargo-machete`, the licence and the README under
##   `cargo-machete-v0.10.1-x86_64-unknown-linux-musl/`, which
##   `stripComponents = 1` removes.
##
## Only the Linux x86_64 archive is pinned: it is the platform the everyday
## Linux desktop needs. The from-source recipe `packages/source/cargo-machete`
## builds the same version from its crates.io release.
##
## The SHA-256 below is the one upstream publishes beside the archive
## (`<asset>.sha256`), and the archive downloaded on 2026-12-10 hashes to
## it. The arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CargoMacheteVersion = "0.10.1"
  CargoMacheteBase =
    "https://github.com/bnjbvr/cargo-machete/releases/download/v" &
    CargoMacheteVersion & "/cargo-machete-v" & CargoMacheteVersion & "-"

package `cargo-machete`:
  provisioning:
    nixPackage "nixpkgs#cargo-machete", executablePath = "bin/cargo-machete",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CargoMacheteBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "785d381985140ffa172246d82089adeb7f2eb9c774d961c48f77a4494023afb5",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "cargo-machete",
      packageId = "cargo-machete@" & CargoMacheteVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cargo-machete@" & CargoMacheteVersion &
        ":linux-x86_64:sha256:785d381985140ffa172246d82089adeb7f2eb9c774d961c48f77a4494023afb5",
      version = CargoMacheteVersion
