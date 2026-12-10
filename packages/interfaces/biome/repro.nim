## biome — the formatter and linter for JavaScript, TypeScript, JSON, CSS and
## GraphQL (biomejs/biome).
##
## Upstream ships bare executables with no archive around them, so every slice
## is `archiveType = "raw"` and the realize step renames the download to the
## declared `executablePath`, which is what makes the program callable as
## `biome` despite the platform-suffixed upstream file name.
##
## * Linux x86_64 and aarch64: `biome-linux-x64-musl` and
##   `biome-linux-arm64-musl`, static builds, chosen over the glibc ones so
##   the program runs without a matching glibc.
##
## Only Linux arms are declared; upstream also publishes macOS and Windows
## builds, which a later change can add.
##
## Upstream publishes no checksum file for its release assets. Each SHA-256
## below was computed over the file downloaded here (2026-12-10), and equals
## the SHA-256 of the `biome` executable inside upstream's npm package of the
## same build (`@biomejs/cli-linux-x64-musl@2.6.10` and
## `@biomejs/cli-linux-arm64-musl@2.6.10`), whose tarballs match the SHA-512
## integrity the npm registry publishes for them.
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 2.3.8; it differs from the release binaries by release only, not
## by the command it provides.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  BiomeVersion = "2.6.10"
  # The release tag is `@biomejs/biome@2.6.10`, percent-encoded in the URL.
  BiomeBase = "https://github.com/biomejs/biome/releases/download/" &
    "%40biomejs%2Fbiome%40" & BiomeVersion & "/biome-"

package biome:
  provisioning:
    nixPackage "nixpkgs#biome", executablePath = "bin/biome",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = BiomeBase & "linux-x64-musl",
      sha256 = "560c8abd9d0d3de7f38ec43dc22e34fce94201ff8fc8bde4ba62d6d599afee1c",
      archiveType = "raw",
      executablePath = "biome",
      packageId = "biome@" & BiomeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:biome@" & BiomeVersion &
        ":linux-x86_64:sha256:560c8abd9d0d3de7f38ec43dc22e34fce94201ff8fc8bde4ba62d6d599afee1c"

    tarball url = BiomeBase & "linux-arm64-musl",
      sha256 = "a68bcddffa701c1ef6f2fb745aff09b4c9a6dfd2147aff22ed0e702c8bf1fedf",
      archiveType = "raw",
      executablePath = "biome",
      packageId = "biome@" & BiomeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:biome@" & BiomeVersion &
        ":linux-aarch64:sha256:a68bcddffa701c1ef6f2fb745aff09b4c9a6dfd2147aff22ed0e702c8bf1fedf"
