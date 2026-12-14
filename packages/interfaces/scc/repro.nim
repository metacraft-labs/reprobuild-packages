## scc — Sloc Cloc and Code: a fast code counter with complexity estimates
## (boyter/scc).
##
## The release archive arm below is version 4.1.0. The Nix arm realizes
## nixpkgs' scc at the catalog's canonical nixpkgs pin, which is 3.5.0, so
## the version depends on the provisioning mode until that pin moves.
##
## Upstream's goreleaser archives for Linux x86_64 hold `scc`
## at their root beside the licence and README, so nothing is stripped; the
## binary is a statically linked Go program (`CGO_ENABLED=0`). The SHA-256
## below was computed over the downloaded archive and matches upstream's
## `checksums.txt` for the release (2026-12-10).
##
## The 4.1.0 binary was built with go1.27.0, which predates the Go 1.27.x
## point releases' standard-library fixes (crypto/tls, crypto/x509,
## net/http, encoding/json, ...); scc reads local files only.
##
## The package is interface-only for now. A from-source recipe, built with
## the Go recipe constructor from the release tag's source archive, is a
## follow-up.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SccVersion = "4.1.0"

package scc:
  provisioning:
    nixPackage "nixpkgs#scc", executablePath = "bin/scc",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/boyter/scc/releases/download/v" &
        SccVersion & "/scc_Linux_x86_64.tar.gz",
      sha256 = "c7328436d3027f4357d3d7853f7dc3ac2bbcb4ca08f1adad91a27c593884079b",
      archiveType = "tar.gz",
      executablePath = "scc",
      packageId = "scc@" & SccVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:scc@" & SccVersion &
        ":linux-x86_64:sha256:c7328436d3027f4357d3d7853f7dc3ac2bbcb4ca08f1adad91a27c593884079b",
      version = SccVersion
