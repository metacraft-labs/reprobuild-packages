## srgn — a code surgeon: grep-like search and replace that understands the
## syntax of the source it reads (tree-sitter scopes for Rust, Python, Go,
## C, C#, TypeScript, HCL).
##
## The release archive arm below is 0.14.2, the version the from-source
## recipe `packages/source/srgn` builds from its crates.io crate: later
## releases need a newer Rust than the catalog has (see that recipe). The Nix
## arm realizes nixpkgs' srgn at the catalog's canonical nixpkgs pin, which
## is 0.14.1, so the version depends on the provisioning mode until that pin
## moves. Upstream publishes release archives for
## Linux x86_64 (glibc 2.34 or newer, dynamically linked), macOS and Windows;
## this module carries the Linux x86_64 one besides the Nix arm. Upstream
## publishes no checksums for its release assets: the SHA-256 below was
## computed over the archive downloaded from the release URL (2026-12-10).
## The archive holds a single `srgn/srgn` executable.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SrgnVersion = "0.14.2"

package srgn:
  provisioning:
    nixPackage "nixpkgs#srgn", executablePath = "bin/srgn",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/alexpovel/srgn/releases/download/srgn-v" &
        SrgnVersion & "/srgn-x86_64-unknown-linux-gnu.tgz",
      sha256 = "7cad2ac87390f49786e666cfcd48011ed7d68ec58569bd951395d9a802096ff5",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "srgn",
      packageId = "srgn@" & SrgnVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:srgn@" & SrgnVersion &
        ":linux-x86_64:sha256:7cad2ac87390f49786e666cfcd48011ed7d68ec58569bd951395d9a802096ff5",
      version = SrgnVersion
