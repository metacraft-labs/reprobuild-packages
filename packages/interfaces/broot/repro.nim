## broot -- a tree view of directories to navigate and act on
## (Canop/broot).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## contribution catalog (reprobuild-nix-packages) does not map the nixpkgs
## attribute `broot` to this name yet. `packages/source/broot` builds it from source.
##
## Upstream publishes one zip per release holding every target's build,
## one directory per target, with no top-level directory. The Linux x86_64
## realization takes the static `x86_64-unknown-linux-musl/broot` from
## `broot_1.62.0.zip` (the same bytes dystroy.org serves under that name).
## Upstream publishes no checksum file: the SHA-256 below was computed over
## the downloaded zip (2026-12-10).

import repro_project_dsl

const
  BrootVersion = "1.62.0"
  BrootZipSha256 =
    "13630ae5d3b011ddc81fca05cb80dbee6189dad3ba393dd477f5f687c7b5106d"

package broot:
  provisioning:
    tarball url = "https://github.com/Canop/broot/releases/download/v" &
        BrootVersion & "/broot_" & BrootVersion & ".zip",
      sha256 = BrootZipSha256,
      archiveType = "zip",
      executablePath = "x86_64-unknown-linux-musl/broot",
      version = BrootVersion,
      packageId = "broot@" & BrootVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:broot@" & BrootVersion &
        ":linux-x86_64:sha256:" & BrootZipSha256
