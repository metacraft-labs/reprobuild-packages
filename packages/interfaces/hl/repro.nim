## hl -- a fast viewer for structured (JSON and logfmt) logs (pamburus/hl).
##
## ## Realizations
##
## * Nix: nixpkgs packages it as `hl-log-viewer`, so the arm is
##   `nixpkgs#hl-log-viewer` at the catalog's shared nixpkgs pin, which
##   carries 0.32.3; the release archive below and the from-source
##   realization (`packages/source/hl`, `hlSource`) are 0.36.5.
## * Linux x86_64: upstream's static musl build from the v0.36.5 GitHub
##   release, `hl-linux-x86_64-musl.tar.gz`, which holds `hl` at its root, so
##   nothing is stripped. The `-gnu` build is not pinned: the musl one runs
##   on any Linux x86_64. Upstream's builds for other platforms are not
##   pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is upstream's own: `nix/binary-hashes.nix` at the
## v0.36.5 tag records it (as the SRI hash
## `sha256-446M0Va/fbN32mzmgBZtDjMKC3fe1fQe9paWrQ6BR7w=`), and the download
## matched it (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  HlVersion = "0.36.5"

package hl:
  provisioning:
    nixPackage "nixpkgs#hl-log-viewer", executablePath = "bin/hl",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/pamburus/hl/releases/download/v" &
        HlVersion & "/hl-linux-x86_64-musl.tar.gz",
      sha256 = "e38e8cd156bf7db377da6ce680166d0e330a0b77ded5f41ef69696ad0e8147bc",
      archiveType = "tar.gz",
      executablePath = "hl",
      packageId = "hl@" & HlVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:hl@" & HlVersion &
        ":linux-x86_64:sha256:e38e8cd156bf7db377da6ce680166d0e330a0b77ded5f41ef69696ad0e8147bc",
      version = HlVersion
