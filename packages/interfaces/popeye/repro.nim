## popeye -- scans a live Kubernetes cluster and reports misconfigured or
## unused resources (https://github.com/derailed/popeye).
##
## The canonical identity of the package. The command is `popeye`; the same
## executable also answers as the kubectl plugin `kubectl-popeye` when it is
## invoked under that name.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `popeye` (0.22.1 at the pinned revision).
## * Upstream's release archives for 0.22.1
##   (https://github.com/derailed/popeye/releases/tag/v0.22.1):
##   `popeye_linux_<arch>.tar.gz`, names without a version, each holding
##   `popeye`, `LICENSE` and `README.md` at the top level, with no
##   directory around them.
## * From source: `packages/source/popeye` builds the same 0.22.1.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `checksums.sha256` (read 2026-12-10); each archive was also downloaded
## and hashed here, matched, and holds `popeye` at its top level.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  PopeyeVersion = "0.22.1"
  PopeyeBase = "https://github.com/derailed/popeye/releases/download/v" &
    PopeyeVersion & "/popeye_"

package popeye:
  provisioning:
    nixPackage "nixpkgs#popeye", executablePath = "bin/popeye",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = PopeyeBase & "linux_amd64.tar.gz",
      sha256 = "d58a3c0ba45805d452c32628320eecdcb5172fd5f42c82e12aeecc7a17eb930b",
      archiveType = "tar.gz",
      executablePath = "popeye",
      packageId = "popeye@" & PopeyeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:popeye@" & PopeyeVersion &
        ":linux-x86_64:sha256:d58a3c0ba45805d452c32628320eecdcb5172fd5f42c82e12aeecc7a17eb930b",
      version = PopeyeVersion

    tarball url = PopeyeBase & "linux_arm64.tar.gz",
      sha256 = "5188b0b521966113580f0fef7769173af6303061dee10df247536f9bb55fe988",
      archiveType = "tar.gz",
      executablePath = "popeye",
      packageId = "popeye@" & PopeyeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:popeye@" & PopeyeVersion &
        ":linux-aarch64:sha256:5188b0b521966113580f0fef7769173af6303061dee10df247536f9bb55fe988",
      version = PopeyeVersion
