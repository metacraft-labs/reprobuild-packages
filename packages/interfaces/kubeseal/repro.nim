## kubeseal -- encrypts a Kubernetes Secret into a SealedSecret that only the
## Sealed Secrets controller in the target cluster can decrypt, so the
## result can be committed to version control
## (https://github.com/bitnami-labs/sealed-secrets).
##
## The canonical identity of the package: the client command `kubeseal`.
## The controller, which upstream ships as a container image, is not part
## of it.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `kubeseal` (0.33.1 at the pinned revision).
## * Upstream's release archives for 0.40.0
##   (https://github.com/bitnami-labs/sealed-secrets/releases/tag/v0.40.0):
##   `kubeseal-0.40.0-linux-<arch>.tar.gz`, each holding `kubeseal`,
##   `LICENSE` and `README.md` at the top level, with no directory around
##   them.
## * From source: `packages/source/kubeseal` builds the same 0.40.0.
##
## 0.40.0 rather than the newer 0.41.2: from 0.41.0 on, upstream's `go.mod`
## requires Go 1.27.3, newer than any Go the catalog provides, so the source
## recipe cannot build it yet, and both realizations stay on one version.
## Nixpkgs' master branch packages 0.40.0 as well.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `sealed-secrets_0.40.0_checksums.txt` (read 2026-12-10); each archive
## was also downloaded and hashed here, matched, and holds `kubeseal` at its
## top level.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KubesealVersion = "0.40.0"
  KubesealBase = "https://github.com/bitnami-labs/sealed-secrets/releases/download/v" &
    KubesealVersion & "/kubeseal-" & KubesealVersion & "-"

package kubeseal:
  provisioning:
    nixPackage "nixpkgs#kubeseal", executablePath = "bin/kubeseal",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KubesealBase & "linux-amd64.tar.gz",
      sha256 = "9314c35916646e9d59c8f06b1314574b4e79c4d76f079433607ed7b697bb5eb7",
      archiveType = "tar.gz",
      executablePath = "kubeseal",
      packageId = "kubeseal@" & KubesealVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kubeseal@" & KubesealVersion &
        ":linux-x86_64:sha256:9314c35916646e9d59c8f06b1314574b4e79c4d76f079433607ed7b697bb5eb7",
      version = KubesealVersion

    tarball url = KubesealBase & "linux-arm64.tar.gz",
      sha256 = "d82f01e9226d194ca7ebc13e3619edefd596b5b433582bcec3d5a8e8b1a03123",
      archiveType = "tar.gz",
      executablePath = "kubeseal",
      packageId = "kubeseal@" & KubesealVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:kubeseal@" & KubesealVersion &
        ":linux-aarch64:sha256:d82f01e9226d194ca7ebc13e3619edefd596b5b433582bcec3d5a8e8b1a03123",
      version = KubesealVersion
