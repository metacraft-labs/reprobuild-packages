## kind -- Kubernetes IN Docker: runs local Kubernetes clusters as
## containers on docker or podman (https://kind.sigs.k8s.io).
##
## The canonical identity of the package. The command is `kind`. It needs a
## container runtime (docker or podman) at run time, which the host
## provides; this package does not declare one.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `kind`.
## * Upstream's release executables for 0.33.0
##   (https://github.com/kubernetes-sigs/kind/releases/tag/v0.33.0):
##   bare, static `kind-linux-<arch>` files with no archive around them, so
##   each arm is `archiveType = "raw"` and the realize step renames the
##   download to `kind`.
## * From source: `packages/source/kind` builds the same 0.33.0.
##
## Each SHA-256 below is the one upstream publishes beside the executable
## (`kind-linux-<arch>.sha256sum`, read 2026-12-10); the linux-amd64 file
## was also downloaded and hashed, and matches.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  KindVersion = "0.33.0"
  KindBase = "https://github.com/kubernetes-sigs/kind/releases/download/v" &
    KindVersion & "/kind-"

package kind:
  provisioning:
    nixPackage "nixpkgs#kind", executablePath = "bin/kind",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = KindBase & "linux-amd64",
      sha256 = "aee6151561422756b764a4ae28e7f44cda5af5a9eead3cc9985112b1de8d8e0d",
      archiveType = "raw",
      executablePath = "kind",
      packageId = "kind@" & KindVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kind@" & KindVersion &
        ":linux-x86_64:sha256:aee6151561422756b764a4ae28e7f44cda5af5a9eead3cc9985112b1de8d8e0d",
      version = KindVersion

    tarball url = KindBase & "linux-arm64",
      sha256 = "20022bee6cfcd5086cb7234d218e3454e6090022f2a8f55d1fa7fcf42c3867a2",
      archiveType = "raw",
      executablePath = "kind",
      packageId = "kind@" & KindVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:kind@" & KindVersion &
        ":linux-aarch64:sha256:20022bee6cfcd5086cb7234d218e3454e6090022f2a8f55d1fa7fcf42c3867a2",
      version = KindVersion
