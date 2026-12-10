## cargo-watch -- watches a Cargo project's sources and runs cargo commands
## (`check` by default) when they change (watchexec/cargo-watch). Run as
## `cargo watch`.
##
## Upstream describes the project as on life support: it will not receive
## further updates, so 8.5.3 (2024-10-02) is its last release, and its
## README recommends `bacon` or `watchexec` instead.
##
## ## Realizations
##
## * Nix: nixpkgs' `cargo-watch`, at the catalog's shared nixpkgs pin, which
##   carries the same 8.5.3.
## * Linux x86_64: upstream's release archive for 8.5.3,
##   `cargo-watch-v8.5.3-x86_64-unknown-linux-musl.tar.xz`, a static musl
##   build. It holds `cargo-watch` beside its man page, zsh completion,
##   licence and README under `cargo-watch-v8.5.3-x86_64-unknown-linux-musl/`,
##   which `stripComponents = 1` removes. Upstream also publishes a glibc
##   build; the static one runs whatever the host's libc, as the other Linux
##   release archives in this catalog do.
##
## Only the Linux x86_64 archive is pinned: it is the platform the everyday
## Linux desktop needs. The from-source recipe `packages/source/cargo-watch`
## builds the same version from its crates.io release.
##
## Upstream publishes SHA-512 and BLAKE3 digests, no SHA-256 (the release's
## `SHA512SUMS` and `B3SUMS`), so the arm is pinned by SHA-512, the digest a
## `tarball` arm takes when upstream publishes no SHA-256. The digest below
## is the `SHA512SUMS` line for
## the archive; the minisign signature upstream publishes for the file
## verifies under the release key in upstream's repository
## (`.github/workflows/release.pub`, key id 82DA795411318171), and the
## archive downloaded on 2026-12-10 hashes to it. The arm declares its
## `version`, because the engine offers an arm without one to unranged uses
## only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CargoWatchVersion = "8.5.3"
  CargoWatchBase =
    "https://github.com/watchexec/cargo-watch/releases/download/v" &
    CargoWatchVersion & "/cargo-watch-v" & CargoWatchVersion & "-"

package `cargo-watch`:
  provisioning:
    nixPackage "nixpkgs#cargo-watch", executablePath = "bin/cargo-watch",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CargoWatchBase & "x86_64-unknown-linux-musl.tar.xz",
      sha512 = "41ea79727021d6daecc0368d78898dec57356cdace9f688a2870f8db2cb430019bcaa7c4182a9121545ef4468dd6788f3769eaf7e7f7a26931d594e0d23d2417",
      archiveType = "tar.xz",
      stripComponents = 1,
      executablePath = "cargo-watch",
      packageId = "cargo-watch@" & CargoWatchVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:cargo-watch@" & CargoWatchVersion &
        ":linux-x86_64:sha512:41ea79727021d6daecc0368d78898dec57356cdace9f688a2870f8db2cb430019bcaa7c4182a9121545ef4468dd6788f3769eaf7e7f7a26931d594e0d23d2417",
      version = CargoWatchVersion
