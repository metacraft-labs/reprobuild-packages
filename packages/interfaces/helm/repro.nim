## helm -- the Kubernetes package manager: renders, installs and upgrades
## charts (https://helm.sh).
##
## The canonical identity of the package. The command is `helm`.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `kubernetes-helm` (the bare `helm` attribute
##   is not the Kubernetes tool in every nixpkgs revision).
## * Upstream's release archives for 4.3.3 on get.helm.sh, the download host
##   https://github.com/helm/helm/releases/tag/v4.3.3 points at:
##   `helm-v4.3.3-linux-<arch>.tar.gz`, each holding `helm`, `LICENSE` and
##   `README.md` under `linux-<arch>/`, which `stripComponents = 1` removes.
##   The executable is static.
## * From source: `packages/source/helm` builds the same 4.3.3.
##
## Each SHA-256 below is the one upstream publishes beside the archive
## (`<archive>.sha256sum`, read 2026-12-10); the linux-amd64 archive was
## also downloaded and hashed, and matches.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  HelmVersion = "4.3.3"
  HelmBase = "https://get.helm.sh/helm-v" & HelmVersion & "-"

package helm:
  provisioning:
    nixPackage "nixpkgs#kubernetes-helm", executablePath = "bin/helm",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = HelmBase & "linux-amd64.tar.gz",
      sha256 = "6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "helm",
      packageId = "helm@" & HelmVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:helm@" & HelmVersion &
        ":linux-x86_64:sha256:6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656",
      version = HelmVersion

    tarball url = HelmBase & "linux-arm64.tar.gz",
      sha256 = "4df87b2eb63600185b960efb3eb16524e4cc50a0165555943639fae4ca462637",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "helm",
      packageId = "helm@" & HelmVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:helm@" & HelmVersion &
        ":linux-aarch64:sha256:4df87b2eb63600185b960efb3eb16524e4cc50a0165555943639fae4ca462637",
      version = HelmVersion
