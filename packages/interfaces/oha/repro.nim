## oha — HTTP load generator with a live terminal UI (hatoo/oha).
##
## The canonical identity of the package. Its source realization is
## `packages/source/oha`, which builds the same release with rustls.
##
## The Linux x86_64 asset is upstream's static musl build of 1.17.0,
## `oha-linux-amd64`, a bare executable with no archive around it, so the
## slice is `archiveType = "raw"` and realize renames the download to `oha`.
## Upstream builds it with its `rustls` and `vsock` features. Upstream
## publishes no checksum file; the SHA-256 below was computed over the asset
## downloaded on 2026-12-10.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries oha 1.12.0, not 1.17.0.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  OhaVersion = "1.17.0"

package oha:
  provisioning:
    nixPackage "nixpkgs#oha", executablePath = "bin/oha",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/hatoo/oha/releases/download/v" &
        OhaVersion & "/oha-linux-amd64",
      sha256 = "85c6eb98066b8c8bd513b2dd96fafd8f9863249ea653606bae1ca2e3a75c43d2",
      archiveType = "raw",
      executablePath = "oha",
      packageId = "oha@" & OhaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:oha@" & OhaVersion &
        ":linux-x86_64:sha256:85c6eb98066b8c8bd513b2dd96fafd8f9863249ea653606bae1ca2e3a75c43d2"
