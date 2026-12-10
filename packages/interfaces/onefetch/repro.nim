## onefetch -- a summary of a git repository in the terminal.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Realizations: the pinned Nixpkgs' `onefetch` attribute; upstream's
## release archive for Linux x86_64 (below); and the source recipe
## `packages/source/onefetch` (`onefetchSource`), which builds the same 3.3.0
## from its crates.io release.
##
## The archive is `onefetch-linux.tar.gz` of the 3.3.0 GitHub release: the
## asset name carries no version, the release path does. It holds `./onefetch`
## alone, a glibc-linked executable, so nothing is stripped.
##
## Upstream publishes no checksum; the SHA-256 below was computed over the
## asset downloaded from the GitHub release (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  OnefetchVersion = "3.3.0"
  OnefetchBase = "https://github.com/o2sh/onefetch/releases/download/" &
    OnefetchVersion & "/"

package onefetch:
  provisioning:
    nixPackage "nixpkgs#onefetch", executablePath = "bin/onefetch",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = OnefetchBase & "onefetch-linux.tar.gz",
      sha256 = "664ca61395157d722cd70eb20549d250b36cfcf4a71aae5229bd928b8afd2301",
      archiveType = "tar.gz",
      executablePath = "onefetch",
      packageId = "onefetch@" & OnefetchVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:onefetch@" & OnefetchVersion &
        ":linux-x86_64:sha256:664ca61395157d722cd70eb20549d250b36cfcf4a71aae5229bd928b8afd2301",
      version = OnefetchVersion
