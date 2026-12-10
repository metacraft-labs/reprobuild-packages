## k3d -- runs k3s, Rancher's lightweight Kubernetes distribution, as
## containers in Docker, for local clusters (https://github.com/k3d-io/k3d).
##
## The canonical identity of the package. The command is `k3d`; it drives a
## container engine at run time, which this package does not provide.
##
## ## Realizations
##
## * Nix: the nixpkgs attribute `k3d` (5.8.3 at the pinned revision).
## * Upstream's release binaries for 5.9.0
##   (https://github.com/k3d-io/k3d/releases/tag/v5.9.0):
##   `k3d-linux-<arch>`, bare static executables with no archive around
##   them, so each slice is `archiveType = "raw"` and the realize step
##   names the download `k3d`. These builds default new clusters to the
##   k3s image `v1.35.5-k3s1`, the version upstream stamped at release.
##
## There is no from-source realization yet. The release's source tree is a
## Go workspace (it carries `go.work`), which the Go build Nixpkgs uses
## turns off with `GOWORK=off`; this repository's `go_package` does not yet
## pass that setting to `go`.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `checksums.txt` (read 2026-12-10); each binary was also downloaded and
## hashed here and matched.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  K3dVersion = "5.9.0"
  K3dBase = "https://github.com/k3d-io/k3d/releases/download/v" &
    K3dVersion & "/k3d-"

package k3d:
  provisioning:
    nixPackage "nixpkgs#k3d", executablePath = "bin/k3d",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = K3dBase & "linux-amd64",
      sha256 = "06d8f25bc3a971c4eb29e0ff08429b180402db0f4dec838c9eac427e296800a0",
      archiveType = "raw",
      executablePath = "k3d",
      packageId = "k3d@" & K3dVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:k3d@" & K3dVersion &
        ":linux-x86_64:sha256:06d8f25bc3a971c4eb29e0ff08429b180402db0f4dec838c9eac427e296800a0",
      version = K3dVersion

    tarball url = K3dBase & "linux-arm64",
      sha256 = "03cde5cf23e6e8e67de5a039ecf26e5b85aca82fba3e5d13dadf904cd218a250",
      archiveType = "raw",
      executablePath = "k3d",
      packageId = "k3d@" & K3dVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:k3d@" & K3dVersion &
        ":linux-aarch64:sha256:03cde5cf23e6e8e67de5a039ecf26e5b85aca82fba3e5d13dadf904cd218a250",
      version = K3dVersion
