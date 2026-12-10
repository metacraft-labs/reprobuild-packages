## gleam -- the Gleam compiler, build tool, formatter and language server
## (gleam-lang/gleam), a statically typed language for the BEAM and
## JavaScript.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Running Gleam
## code on its Erlang target needs the `erlang` package beside it; the
## binary itself has no runtime dependency.
##
## Realizations:
##
## * nixpkgs' `gleam` at the canonical pin;
## * upstream's release archives for Linux, version 1.19.2:
##   `gleam-v1.19.2-<arch>-unknown-linux-musl.tar.gz` for x86_64 and
##   aarch64, each holding one statically linked `gleam` at its root, so
##   nothing is stripped. Each SHA-256 below is the one upstream publishes
##   beside the archive (`<archive>.sha256`), and matches the digest of the
##   bytes downloaded on 2026-12-10;
## * the from-source recipe `packages/source/gleam`, the same version.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  GleamVersion = "1.19.2"
  GleamBase = "https://github.com/gleam-lang/gleam/releases/download/v" &
    GleamVersion & "/gleam-v" & GleamVersion & "-"

package gleam:
  provisioning:
    nixPackage "nixpkgs#gleam", executablePath = "bin/gleam",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = GleamBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "2ba2afb66ca9f6dcc01a4a6e9169b6942963bad6483bec9571ddc078cfe6f41f",
      archiveType = "tar.gz",
      executablePath = "gleam",
      packageId = "gleam@" & GleamVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gleam@" & GleamVersion &
        ":linux-x86_64:sha256:2ba2afb66ca9f6dcc01a4a6e9169b6942963bad6483bec9571ddc078cfe6f41f"

    tarball url = GleamBase & "aarch64-unknown-linux-musl.tar.gz",
      sha256 = "d1d1a9d53f6b317c0563a4806873c8ccace54291ead023373728af379402d4f1",
      archiveType = "tar.gz",
      executablePath = "gleam",
      packageId = "gleam@" & GleamVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:gleam@" & GleamVersion &
        ":linux-aarch64:sha256:d1d1a9d53f6b317c0563a4806873c8ccace54291ead023373728af379402d4f1"
