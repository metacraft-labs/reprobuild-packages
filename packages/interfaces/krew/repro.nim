## krew -- the plugin manager for kubectl: it finds, installs and upgrades
## kubectl plugins from the krew index (https://github.com/kubernetes-sigs/krew).
##
## The canonical identity of the package. The command is `krew`. Upstream's
## own installation flow runs the downloaded binary as `krew install krew`,
## which installs krew under the user's `$KREW_ROOT` as the kubectl plugin
## `kubectl-krew`; that copy is the user's, not this package's.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `krew` (0.4.5 at the pinned revision).
## * Upstream's release archives for 0.5.0
##   (https://github.com/kubernetes-sigs/krew/releases/tag/v0.5.0):
##   `krew-linux_<arch>.tar.gz`, each holding `./LICENSE` and the
##   executable `./krew-linux_<arch>`, named for its platform, with no
##   directory around them. The slices declare that file as the executable
##   and `krew` as its alias, so realize places a copy named `krew` beside
##   it and the package's command on PATH is `krew`.
## * From source: `packages/source/krew` builds the same 0.5.0.
##
## Each SHA-256 below is the one upstream publishes beside the archive
## (`krew-linux_<arch>.tar.gz.sha256`, read 2026-12-10) and in the release's
## `krew.yaml`; each archive was also downloaded and hashed here, matched,
## and holds the declared executable.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KrewVersion = "0.5.0"
  KrewBase = "https://github.com/kubernetes-sigs/krew/releases/download/v" &
    KrewVersion & "/krew-"

package krew:
  provisioning:
    nixPackage "nixpkgs#krew", executablePath = "bin/krew",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KrewBase & "linux_amd64.tar.gz",
      sha256 = "5d5a221fffdf331d1c5c68d9917530ecd102e0def5b5a6d62eeed1c404efb28a",
      archiveType = "tar.gz",
      executablePath = "krew-linux_amd64",
      executableAlias = "krew",
      packageId = "krew@" & KrewVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:krew@" & KrewVersion &
        ":linux-x86_64:sha256:5d5a221fffdf331d1c5c68d9917530ecd102e0def5b5a6d62eeed1c404efb28a",
      version = KrewVersion

    tarball url = KrewBase & "linux_arm64.tar.gz",
      sha256 = "ab7a98b992424e76b6c162f8b67fb76c4b1e243598aa2807bdf226752f964548",
      archiveType = "tar.gz",
      executablePath = "krew-linux_arm64",
      executableAlias = "krew",
      packageId = "krew@" & KrewVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:krew@" & KrewVersion &
        ":linux-aarch64:sha256:ab7a98b992424e76b6c162f8b67fb76c4b1e243598aa2807bdf226752f964548",
      version = KrewVersion
