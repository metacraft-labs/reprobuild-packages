## mcfly -- shell history search ranked by a small neural network
## (cantino/mcfly).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## contribution catalog (reprobuild-nix-packages) does not map the nixpkgs
## attribute `mcfly` to this name yet. `packages/source/mcfly` builds it from source.
##
## Upstream's own Linux x86_64 release archive for 0.9.4 is the static
## `x86_64-unknown-linux-musl` build, `mcfly-v0.9.4-x86_64-unknown-linux-musl.tar.gz`,
## with `mcfly` at its root, so nothing is stripped. Upstream publishes no
## x86_64 linux-gnu build and no checksum file: the SHA-256 below was
## computed over the downloaded asset (2026-12-10).

import repro_project_dsl

const
  McflyVersion = "0.9.4"
  McflyLinuxX8664Sha256 =
    "72d2c6fdaa111ac96c2cf725fc40e313e2856643482be58608911a09440313f1"

package mcfly:
  provisioning:
    tarball url = "https://github.com/cantino/mcfly/releases/download/v" &
        McflyVersion & "/mcfly-v" & McflyVersion &
        "-x86_64-unknown-linux-musl.tar.gz",
      sha256 = McflyLinuxX8664Sha256,
      archiveType = "tar.gz",
      executablePath = "mcfly",
      version = McflyVersion,
      packageId = "mcfly@" & McflyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mcfly@" & McflyVersion &
        ":linux-x86_64:sha256:" & McflyLinuxX8664Sha256
