## gitleaks -- finds hardcoded secrets (passwords, API keys, tokens) in git
## history and in files.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `gitleaks` attribute; upstream's
## release archive for Linux x86_64 (below); and the source recipe
## `packages/source/gitleaks` (`gitleaksSource`), which builds the same
## 8.30.1 from its tag. Scanning a repository runs `git`, which none of the
## realizations bundles.
##
## The archive is GoReleaser's `gitleaks_8.30.1_linux_x64.tar.gz`, holding
## `gitleaks`, `LICENSE` and `README.md` at its root.
##
## The SHA-256 below was computed over the asset downloaded from the GitHub
## release and matches upstream's `gitleaks_8.30.1_checksums.txt`
## (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GitleaksVersion = "8.30.1"
  GitleaksBase = "https://github.com/gitleaks/gitleaks/releases/download/v" &
    GitleaksVersion & "/gitleaks_" & GitleaksVersion & "_"

package gitleaks:
  provisioning:
    nixPackage "nixpkgs#gitleaks", executablePath = "bin/gitleaks",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GitleaksBase & "linux_x64.tar.gz",
      sha256 = "551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb",
      archiveType = "tar.gz",
      executablePath = "gitleaks",
      packageId = "gitleaks@" & GitleaksVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gitleaks@" & GitleaksVersion &
        ":linux-x86_64:sha256:551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb",
      version = GitleaksVersion
