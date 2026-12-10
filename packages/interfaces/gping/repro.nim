## gping — ping, with a live terminal graph (orf/gping).
##
## The canonical identity of the package. Its source realization is
## `packages/source/gping`, which builds the same release.
##
## The Linux x86_64 archive is upstream's static musl build of 1.21.0,
## `gping-Linux-musl-x86_64.tar.gz`, which holds `gping` and `gping.1` at its
## root, so nothing is stripped. Upstream publishes no checksum file; the
## SHA-256 below was computed over the asset downloaded on 2026-12-10.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries gping 1.20.1, not 1.21.0.
##
## At run time gping runs iputils' `ping` from `PATH`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GpingVersion = "1.21.0"
  GpingBase = "https://github.com/orf/gping/releases/download/gping-v" &
    GpingVersion & "/gping-"

package gping:
  provisioning:
    nixPackage "nixpkgs#gping", executablePath = "bin/gping",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GpingBase & "Linux-musl-x86_64.tar.gz",
      sha256 = "cea59e22f6faf941f054cf0925433a2e3e4e6c42dc5c778b0265279a5056aeec",
      archiveType = "tar.gz",
      executablePath = "gping",
      packageId = "gping@" & GpingVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gping@" & GpingVersion &
        ":linux-x86_64:sha256:cea59e22f6faf941f054cf0925433a2e3e4e6c42dc5c778b0265279a5056aeec"
