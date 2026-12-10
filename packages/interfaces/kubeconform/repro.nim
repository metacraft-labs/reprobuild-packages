## kubeconform -- validates Kubernetes manifests against the JSON schemas
## of the Kubernetes API and of custom resources, offline when the schemas
## are local (https://github.com/yannh/kubeconform).
##
## The canonical identity of the package. The command is `kubeconform`.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `kubeconform` (0.7.0 at the pinned revision).
## * Upstream's release archives for 0.8.0
##   (https://github.com/yannh/kubeconform/releases/tag/v0.8.0):
##   `kubeconform-linux-<arch>.tar.gz`, names without a version, each
##   holding `kubeconform` and `LICENSE` at the top level, with no
##   directory around them.
## * From source: `packages/source/kubeconform` builds the same 0.8.0.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `CHECKSUMS` (read 2026-12-10); each archive was also downloaded and
## hashed here, matched, and holds `kubeconform` at its top level.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KubeconformVersion = "0.8.0"
  KubeconformBase = "https://github.com/yannh/kubeconform/releases/download/v" &
    KubeconformVersion & "/kubeconform-"

package kubeconform:
  provisioning:
    nixPackage "nixpkgs#kubeconform", executablePath = "bin/kubeconform",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KubeconformBase & "linux-amd64.tar.gz",
      sha256 = "9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883",
      archiveType = "tar.gz",
      executablePath = "kubeconform",
      packageId = "kubeconform@" & KubeconformVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kubeconform@" & KubeconformVersion &
        ":linux-x86_64:sha256:9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883",
      version = KubeconformVersion

    tarball url = KubeconformBase & "linux-arm64.tar.gz",
      sha256 = "1f53fc8e81258197a35e8603054162a5af1de8c5af13746c71ab680d9534ed87",
      archiveType = "tar.gz",
      executablePath = "kubeconform",
      packageId = "kubeconform@" & KubeconformVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:kubeconform@" & KubeconformVersion &
        ":linux-aarch64:sha256:1f53fc8e81258197a35e8603054162a5af1de8c5af13746c71ab680d9534ed87",
      version = KubeconformVersion
