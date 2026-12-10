## sesh -- the smart tmux session manager (joshmedeski/sesh).
##
## One picker over tmux sessions, zoxide directories and configured
## projects; it drives `tmux` and `zoxide` at run time.
##
## Realizations:
##
## * Nix: nixpkgs' `sesh` at the catalog's shared pin, which resolves an
##   older release (2.19.0); it differs from the archives below by release
##   only, not by the command it provides.
## * Linux x86_64 and aarch64: upstream's own release archives for 2.36.0,
##   the release `packages/source/sesh` builds. Each holds the static `sesh`
##   executable at its root beside `share/man/man1/sesh.1`, so nothing is
##   stripped.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `sesh_2.36.0_checksums.txt`; the downloaded archives matched it
## (2026-12-10). Upstream's macOS and Windows builds are not pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SeshVersion = "2.36.0"
  SeshBase = "https://github.com/joshmedeski/sesh/releases/download/v" &
    SeshVersion & "/sesh_"

package sesh:
  provisioning:
    nixPackage "nixpkgs#sesh", executablePath = "bin/sesh",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = SeshBase & "Linux_x86_64.tar.gz",
      sha256 = "35d04bdbf85a0460b74ecda593b68d8eb1c52657e2cc4b8d3e52a94d82335ce7",
      archiveType = "tar.gz",
      executablePath = "sesh",
      packageId = "sesh@" & SeshVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:sesh@" & SeshVersion &
        ":linux-x86_64:sha256:35d04bdbf85a0460b74ecda593b68d8eb1c52657e2cc4b8d3e52a94d82335ce7"

    tarball url = SeshBase & "Linux_arm64.tar.gz",
      sha256 = "1ec3a77227ec4d0e6b80347f2c13643da1824bac33193ad059f9b0d9fa67ac30",
      archiveType = "tar.gz",
      executablePath = "sesh",
      packageId = "sesh@" & SeshVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:sesh@" & SeshVersion &
        ":linux-aarch64:sha256:1ec3a77227ec4d0e6b80347f2c13643da1824bac33193ad059f9b0d9fa67ac30"
