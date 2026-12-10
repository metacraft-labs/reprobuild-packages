## kustomize -- template-free customization of Kubernetes manifests
## (https://kustomize.io).
##
## The canonical identity of the package. The command is `kustomize`.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `kustomize`.
## * Upstream's release archives for 5.8.3
##   (https://github.com/kubernetes-sigs/kustomize/releases/tag/kustomize%2Fv5.8.3):
##   `kustomize_v5.8.3_linux_<arch>.tar.gz`, each holding the static
##   `kustomize` executable alone, at the top level.
##
## There is no from-source recipe yet. The CLI is the `kustomize/`
## sub-module of upstream's repository, built from that directory (Nixpkgs
## sets `modRoot = "kustomize"`), and `go_package` builds a module only
## from the root of the fetched tree; 5.8.3 also requires Go 1.27, newer
## than any Go the catalog provides.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `checksums.txt` (read 2026-12-10); the linux_amd64 archive was also
## downloaded and hashed, and matches.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KustomizeVersion = "5.8.3"
  KustomizeBase =
    "https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize%2Fv" &
    KustomizeVersion & "/kustomize_v" & KustomizeVersion & "_"

package kustomize:
  provisioning:
    nixPackage "nixpkgs#kustomize", executablePath = "bin/kustomize",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KustomizeBase & "linux_amd64.tar.gz",
      sha256 = "cb9e31198d3f63b44848bd0afc4c8efc56e6cfef9c93a4a39a211940e6decd61",
      archiveType = "tar.gz",
      executablePath = "kustomize",
      packageId = "kustomize@" & KustomizeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kustomize@" & KustomizeVersion &
        ":linux-x86_64:sha256:cb9e31198d3f63b44848bd0afc4c8efc56e6cfef9c93a4a39a211940e6decd61",
      version = KustomizeVersion

    tarball url = KustomizeBase & "linux_arm64.tar.gz",
      sha256 = "9867b76482cfc6d25b546abc1d2b5a32bd137505aba640649b4b378f64f6d68f",
      archiveType = "tar.gz",
      executablePath = "kustomize",
      packageId = "kustomize@" & KustomizeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:kustomize@" & KustomizeVersion &
        ":linux-aarch64:sha256:9867b76482cfc6d25b546abc1d2b5a32bd137505aba640649b4b378f64f6d68f",
      version = KustomizeVersion
