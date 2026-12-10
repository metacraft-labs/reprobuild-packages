## kopia -- fast, encrypted, deduplicating backups (kopia/kopia).
##
## The `kopia` command-line program: snapshots of directories into a
## repository on a local filesystem, SFTP, WebDAV, rclone or an object store,
## with client-side encryption, compression and deduplication, plus the
## repository server and its built-in web UI. KopiaUI, upstream's separate
## Electron desktop application, is a different program and is not part of
## this package.
##
## ## Realizations
##
## * Nix: `nixpkgs#kopia` at the canonical nixpkgs revision, which carries
##   0.22.3.
## * Linux x86_64: upstream's release archive for 0.23.1,
##   `kopia-0.23.1-linux-x64.tar.gz`, which holds `kopia`, `LICENSE` and
##   `README.md` under `kopia-0.23.1-linux-x64/`; `stripComponents = 1`
##   removes that directory. The executable is static (built with
##   `CGO_ENABLED=0`). Its SHA-256 below is the one upstream publishes in the
##   release's `checksums.txt`, and it matches the archive downloaded from
##   the release (2026-12-10).
## * From source: `packages/source/kopia` builds the same 0.23.1 with the
##   catalog's `go`.
##
## The arm declares its `version`, so a ranged `uses:` (`"kopia >=0.23"`)
## can select it.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KopiaVersion = "0.23.1"
  KopiaBase = "https://github.com/kopia/kopia/releases/download/v" &
    KopiaVersion & "/kopia-" & KopiaVersion

package kopia:
  provisioning:
    nixPackage "nixpkgs#kopia", executablePath = "bin/kopia",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KopiaBase & "-linux-x64.tar.gz",
      sha256 = "416d0f84a3dbb321a8b2d8f0997b1a0a6e915babe79ee76fa6e4d2bd1e1c5178",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "kopia",
      packageId = "kopia@" & KopiaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kopia@" & KopiaVersion &
        ":linux-x86_64:sha256:416d0f84a3dbb321a8b2d8f0997b1a0a6e915babe79ee76fa6e4d2bd1e1c5178",
      version = KopiaVersion
