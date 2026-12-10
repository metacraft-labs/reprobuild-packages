## git-sizer -- size metrics for a git repository, and the ones likely to
## cause trouble.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `git-sizer` attribute; upstream's
## release archive for Linux x86_64 (below); and the source recipe
## `packages/source/git-sizer` (`gitSizerSource`), which builds the same 1.6.0
## from its tag. It reads the repository through `git`, which none of the
## realizations bundles.
##
## The archive is `git-sizer-1.6.0-linux-amd64.zip`, made by upstream's
## `make releases`: `git-sizer`, `README.md` and two licence files at its
## root.
##
## Upstream publishes no checksum; the SHA-256 below was computed over the
## asset downloaded from the GitHub release (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GitSizerVersion = "1.6.0"
  GitSizerBase = "https://github.com/github/git-sizer/releases/download/v" &
    GitSizerVersion & "/git-sizer-" & GitSizerVersion & "-"

package `git-sizer`:
  provisioning:
    nixPackage "nixpkgs#git-sizer", executablePath = "bin/git-sizer",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GitSizerBase & "linux-amd64.zip",
      sha256 = "392d01906c0e787c2bdc9e6e8b172a7e2004cb36c0ae592f15f00fc81bc88862",
      archiveType = "zip",
      executablePath = "git-sizer",
      packageId = "git-sizer@" & GitSizerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:git-sizer@" & GitSizerVersion &
        ":linux-x86_64:sha256:392d01906c0e787c2bdc9e6e8b172a7e2004cb36c0ae592f15f00fc81bc88862",
      version = GitSizerVersion
