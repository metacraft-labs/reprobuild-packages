## bore — expose a local TCP port through a tunnel to a `bore server`
## (ekzhang/bore).
##
## Upstream publishes its command-line crate as `bore-cli`; the command, and
## this package, are `bore`. `packages/source/bore` builds the same release
## from source.
##
## Version 0.6.0, upstream's latest release:
##
## * Nix: nixpkgs's `bore-cli` attribute, which is 0.6.0 at the catalog's
##   pinned revision. nixpkgs's plain `bore` attribute is a different
##   program (a DNS query tool) that also installs `bin/bore`, so the route
##   names `bore-cli` explicitly.
## * Linux x86_64: `bore-v0.6.0-x86_64-unknown-linux-musl.tar.gz`, a
##   static-pie executable with `bore` at the archive root, so nothing is
##   stripped.
##
## The SHA-256 below was computed over the archive downloaded on 2026-12-10;
## upstream publishes no checksum file of its own. Only the Linux x86_64
## archive is pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  BoreVersion = "0.6.0"
  BoreBase = "https://github.com/ekzhang/bore/releases/download/v" &
    BoreVersion & "/bore-v" & BoreVersion & "-"

package bore:
  provisioning:
    nixPackage "nixpkgs#bore-cli", executablePath = "bin/bore",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = BoreBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "e484d1e3acba77169b773f31a5bfb34192d4b660f44a094a658a2522cd2270f7",
      archiveType = "tar.gz",
      executablePath = "bore",
      packageId = "bore@" & BoreVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:bore@" & BoreVersion &
        ":linux-x86_64:sha256:e484d1e3acba77169b773f31a5bfb34192d4b660f44a094a658a2522cd2270f7",
      version = BoreVersion
