## coredns -- the plugin-based DNS server (coredns/coredns).
##
## The canonical identity of the package. No source recipe yet: the
## GitHub tag archive of the release could not be downloaded where this
## identity was written, and 1.15.0's `go.mod` needs Go 1.26, newer than
## the catalog's Go.
##
## Realizations:
##
## * nixpkgs' `coredns` at the pinned nixpkgs (1.13.1 there), `bin/coredns`.
## * Upstream's Linux release archives for 1.15.0, the current release:
##   `coredns_1.15.0_linux_<arch>.tgz`, each holding the statically linked
##   `coredns` at its root, so nothing is stripped. Each SHA-256 below was
##   computed over the downloaded archive and matches upstream's
##   `<archive>.sha256` for the release (2026-12-10). Upstream also
##   publishes macOS and Windows archives, which are not pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CorednsVersion = "1.15.0"
  CorednsBase = "https://github.com/coredns/coredns/releases/download/v" &
    CorednsVersion & "/coredns_" & CorednsVersion & "_"

package coredns:
  provisioning:
    nixPackage "nixpkgs#coredns", executablePath = "bin/coredns",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CorednsBase & "linux_amd64.tgz",
      sha256 = "2495c5b8f3fab6d0a336c397f1227b75406d86e6ec7125744a29df9e936ab8cd",
      archiveType = "tar.gz",
      executablePath = "coredns",
      packageId = "coredns@" & CorednsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:coredns@" & CorednsVersion &
        ":linux-x86_64:sha256:2495c5b8f3fab6d0a336c397f1227b75406d86e6ec7125744a29df9e936ab8cd"

    tarball url = CorednsBase & "linux_arm64.tgz",
      sha256 = "73a5bf107c9791d57741ccd59ad138ab00bcd5bb3f62e2e28c999f5c047334a4",
      archiveType = "tar.gz",
      executablePath = "coredns",
      packageId = "coredns@" & CorednsVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:coredns@" & CorednsVersion &
        ":linux-aarch64:sha256:73a5bf107c9791d57741ccd59ad138ab00bcd5bb3f62e2e28c999f5c047334a4"
