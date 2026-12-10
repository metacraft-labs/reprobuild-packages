## srgn — a code surgeon: grep-like search and replace that understands the
## syntax of the source it reads (tree-sitter scopes for Rust, Python, Go,
## C, C#, TypeScript, HCL).
##
## Version 0.14.4. Upstream publishes release archives for Linux x86_64
## (glibc 2.34 or newer, dynamically linked), macOS and Windows; this module
## carries the Linux x86_64 one besides the Nix arm. Upstream publishes no
## checksums for its release assets: the SHA-256 below was computed over the
## archive downloaded from the release URL (2026-12-10). The archive holds a
## single `srgn/srgn` executable. The from-source recipe `packages/source/srgn`
## builds the same version from its crates.io crate.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SrgnVersion = "0.14.4"

package srgn:
  provisioning:
    nixPackage "nixpkgs#srgn", executablePath = "bin/srgn",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/alexpovel/srgn/releases/download/srgn-v" &
        SrgnVersion & "/srgn-x86_64-unknown-linux-gnu.tgz",
      sha256 = "53142c3f50cc4eb90a3a0ce05a343e3310a6cbdc0222b17a926caf398d21bdcf",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "srgn",
      packageId = "srgn@" & SrgnVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:srgn@" & SrgnVersion &
        ":linux-x86_64:sha256:53142c3f50cc4eb90a3a0ce05a343e3310a6cbdc0222b17a926caf398d21bdcf",
      version = SrgnVersion
