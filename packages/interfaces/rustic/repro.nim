## rustic -- encrypted, deduplicated backups in the restic repository
## format (rustic-rs/rustic).
##
## The `rustic` command-line program: snapshots of directories into a
## repository on a local filesystem or a remote backend, and restores from
## it. It reads and writes restic's repository format, so restic and rustic
## can share a repository. crates.io publishes it as `rustic-rs`; the
## executable, and this package, is `rustic`.
##
## ## Realizations
##
## * Nix: `nixpkgs#rustic` at the canonical nixpkgs revision, which carries
##   0.10.2.
## * Linux x86_64: upstream's release archive for 0.12.0 built for musl,
##   `rustic-v0.12.0-x86_64-unknown-linux-musl.tar.gz`, a static executable.
##   The archive holds `rustic` at its root beside `config/` and `docs/`, so
##   nothing is stripped. Its SHA-256 below is the one upstream publishes
##   beside the archive (`<archive>.sha256`), and it matches the archive
##   downloaded from the release (2026-12-10). Upstream builds it with its
##   `release` feature set, which adds a `self-update` command, and without
##   `mount`, which upstream enables only for its glibc build.
## * From source: `packages/source/rustic` builds the same 0.12.0 from the
##   crate.
##
## The arm declares its `version`, so a ranged `uses:` (`"rustic >=0.12"`)
## can select it.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  RusticVersion = "0.12.0"
  RusticReleaseBase =
    "https://github.com/rustic-rs/rustic/releases/download/v" &
    RusticVersion & "/rustic-v" & RusticVersion & "-"

package rustic:
  provisioning:
    nixPackage "nixpkgs#rustic", executablePath = "bin/rustic",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = RusticReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "c7dc0772bb6e81f9acdcd7c2642c076c99455b20e3a57b2dfc1b7caee0035184",
      archiveType = "tar.gz",
      executablePath = "rustic",
      packageId = "rustic@" & RusticVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rustic@" & RusticVersion &
        ":linux-x86_64:sha256:c7dc0772bb6e81f9acdcd7c2642c076c99455b20e3a57b2dfc1b7caee0035184",
      version = RusticVersion
