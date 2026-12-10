## git-cliff -- a changelog generator that reads conventional commits.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `git-cliff` attribute; upstream's
## release archive for Linux x86_64 (below); and the source recipe
## `packages/source/git-cliff` (`gitCliffSource`), which builds the same
## 2.14.2 from its crates.io release.
##
## The archive is upstream's static musl build,
## `git-cliff-2.14.2-x86_64-unknown-linux-musl.tar.gz`, which holds
## `git-cliff`, `git-cliff-completions`, the licences and the changelog under
## `git-cliff-2.14.2/`; `stripComponents = 1` removes that directory. Only the
## Linux x86_64 arm is pinned here.
##
## The SHA-256 below was computed over the asset downloaded from the GitHub
## release, whose bytes match the SHA-512 upstream publishes beside it
## (`.sha512`, 2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GitCliffVersion = "2.14.2"
  GitCliffBase = "https://github.com/orhun/git-cliff/releases/download/v" &
    GitCliffVersion & "/git-cliff-" & GitCliffVersion

package `git-cliff`:
  provisioning:
    nixPackage "nixpkgs#git-cliff", executablePath = "bin/git-cliff",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GitCliffBase & "-x86_64-unknown-linux-musl.tar.gz",
      sha256 = "fa21e2fc70046fcfd0e43e5e4613873ab799aff3d9dc8559c00d31b270e417d0",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "git-cliff",
      packageId = "git-cliff@" & GitCliffVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:git-cliff@" & GitCliffVersion &
        ":linux-x86_64:sha256:fa21e2fc70046fcfd0e43e5e4613873ab799aff3d9dc8559c00d31b270e417d0",
      version = GitCliffVersion
