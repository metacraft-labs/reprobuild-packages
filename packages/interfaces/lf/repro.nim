## lf -- "list files", the terminal file manager written in Go.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## realization follows the catalog's shared nixpkgs pin (attribute `lf`).
## The from-source recipe `packages/source/lf` builds the same release.
##
## The Linux x86_64 archive is upstream's own release asset for r42,
## `lf-linux-amd64.tar.gz`, holding a single static `lf` at its root, so
## nothing is stripped. Upstream publishes no checksum file; the SHA-256 below
## was computed over the downloaded asset (2026-12-10). Its build info names
## go1.25.0, `-trimpath`, `CGO_ENABLED=0` and the r42 commit, and a
## `go build -trimpath -ldflags="-s -w -X main.gVersion=r42"` of that commit
## with go1.25.0 reproduces it byte for byte.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  LfVersion = "r42"
  LfLinuxAmd64Sha256 =
    "c6abe6c0c11a0a4ae89754884aad67de18decc113935cbc5eaa57dc0d1850fb4"

package lf:
  provisioning:
    nixPackage "nixpkgs#lf", executablePath = "bin/lf",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/gokcehan/lf/releases/download/" &
        LfVersion & "/lf-linux-amd64.tar.gz",
      sha256 = LfLinuxAmd64Sha256,
      archiveType = "tar.gz",
      executablePath = "lf",
      packageId = "lf@" & LfVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:lf@" & LfVersion & ":linux-x86_64:sha256:" &
        LfLinuxAmd64Sha256
