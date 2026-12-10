## stern -- tails the logs of many Kubernetes pods and containers at once,
## colour-coded by pod (https://github.com/stern/stern).
##
## The canonical identity of the package. The command is `stern`.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `stern`.
## * Upstream's release archives for 1.34.0
##   (https://github.com/stern/stern/releases/tag/v1.34.0):
##   `stern_1.34.0_linux_<arch>.tar.gz`, each holding `stern` and `LICENSE`
##   at the top level, with no directory around them.
## * From source: `packages/source/stern` builds the same 1.34.0.
##
## 1.34.0 rather than the newer 1.35.0: 1.35.0's `go.mod` requires Go
## 1.27.2, newer than any Go the catalog provides, so the source recipe
## cannot build it yet, and both realizations stay on one version.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `checksums.txt` (read 2026-12-10); the linux_amd64 archive was also
## downloaded and hashed, and matches.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SternVersion = "1.34.0"
  SternBase = "https://github.com/stern/stern/releases/download/v" &
    SternVersion & "/stern_" & SternVersion & "_"

package stern:
  provisioning:
    nixPackage "nixpkgs#stern", executablePath = "bin/stern",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = SternBase & "linux_amd64.tar.gz",
      sha256 = "7754adfa653939240f7d20fff4ada9b69cda40c9e70732301f67bb8045f1ef3e",
      archiveType = "tar.gz",
      executablePath = "stern",
      packageId = "stern@" & SternVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:stern@" & SternVersion &
        ":linux-x86_64:sha256:7754adfa653939240f7d20fff4ada9b69cda40c9e70732301f67bb8045f1ef3e",
      version = SternVersion

    tarball url = SternBase & "linux_arm64.tar.gz",
      sha256 = "e215cfc5e42d71e93b77d3fac8f0df7d736271f44b2d92a5b417eaa588edff3a",
      archiveType = "tar.gz",
      executablePath = "stern",
      packageId = "stern@" & SternVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:stern@" & SternVersion &
        ":linux-aarch64:sha256:e215cfc5e42d71e93b77d3fac8f0df7d736271f44b2d92a5b417eaa588edff3a",
      version = SternVersion
