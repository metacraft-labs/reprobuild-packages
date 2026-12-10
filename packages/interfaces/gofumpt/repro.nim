## gofumpt -- the stricter Go formatter (mvdan/gofumpt).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its command is
## `gofumpt`; it formats source on its own and needs no Go toolchain.
##
## Two realizations:
##
## * Nix: the nixpkgs attribute `gofumpt`, which installs `bin/gofumpt`. The
##   pinned nixpkgs carries 0.9.2.
## * Linux x86_64: upstream's release binary for 0.12.0,
##   `gofumpt_v0.12.0_linux_amd64`, a bare static executable with no archive
##   around it (`archiveType = "raw"`): the realize step names it
##   `gofumpt`. Upstream publishes no checksum file for its release
##   binaries, so its SHA-256 is computed over the bytes downloaded on
##   2026-12-10 from the release.
##
## The from-source recipe `packages/source/gofumpt` builds the same 0.12.0
## release.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GofumptVersion* = "0.12.0"
  GofumptLinuxAmd64Sha256* =
    "3bc4fcad497439918f5f56d4987de4709a99da0a355e6bec13a7278532b01d38"

package gofumpt:
  provisioning:
    nixPackage "nixpkgs#gofumpt", executablePath = "bin/gofumpt",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/mvdan/gofumpt/releases/download/v" &
        GofumptVersion & "/gofumpt_v" & GofumptVersion & "_linux_amd64",
      sha256 = GofumptLinuxAmd64Sha256,
      archiveType = "raw",
      executablePath = "gofumpt",
      version = GofumptVersion,
      packageId = "gofumpt@" & GofumptVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gofumpt@" & GofumptVersion &
        ":linux-x86_64:sha256:" & GofumptLinuxAmd64Sha256
