## git-town -- high-level commands for branch workflows (sync, ship, stacked
## branches) on top of git.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `git-town` attribute; upstream's
## release archive for Linux x86_64 (below); and the source recipe
## `packages/source/git-town` (`gitTownSource`), which builds the same 24.2.0
## from its tag. Every command runs `git`, which none of the realizations
## bundles (Nixpkgs wraps its build with git on `PATH`).
##
## The archive is GoReleaser's `git-town_linux_intel_64.tar.gz`, holding
## `git-town`, `CHANGELOG.md`, `LICENSE` and `README.md` at its root.
##
## The SHA-256 below was computed over the asset downloaded from the GitHub
## release and matches upstream's `checksums.txt` (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GitTownVersion = "24.2.0"
  GitTownBase = "https://github.com/git-town/git-town/releases/download/v" &
    GitTownVersion & "/git-town_"

package `git-town`:
  provisioning:
    nixPackage "nixpkgs#git-town", executablePath = "bin/git-town",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GitTownBase & "linux_intel_64.tar.gz",
      sha256 = "32ed5e9a7d96784c1aede35bc233c2fcd548e36042688a938278f7b5aa49851c",
      archiveType = "tar.gz",
      executablePath = "git-town",
      packageId = "git-town@" & GitTownVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:git-town@" & GitTownVersion &
        ":linux-x86_64:sha256:32ed5e9a7d96784c1aede35bc233c2fcd548e36042688a938278f7b5aa49851c",
      version = GitTownVersion
