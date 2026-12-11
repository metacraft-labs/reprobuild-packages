## checkmake — a linter for Makefiles (checkmake/checkmake).
##
## Upstream ships bare executables with no archive around them, so every slice
## is `archiveType = "raw"` and the realize step renames the download to the
## declared `executablePath`, which is what makes the program callable as
## `checkmake` despite the versioned upstream file name.
##
## * Linux x86_64: `checkmake-v0.3.2.linux.amd64`. Unlike the other builds
##   this one is built with cgo and is dynamically linked. Its program
##   interpreter is `/lib64/ld-linux-x86-64.so.2`; it needs `libc.so.6` and
##   `libresolv.so.2`, both from glibc, and no other library; and its newest
##   glibc symbol version is `GLIBC_2.34`, so it runs only where glibc 2.34
##   or newer is installed at those paths (read with `readelf -d -l -V`,
##   2026-12-11). A host without them can use the Nix realization or the
##   source recipe instead.
## * Linux aarch64: `checkmake-v0.3.2.linux.arm64`, static.
##
## Only Linux arms are declared; upstream also publishes macOS and Windows
## builds, which a later change can add.
##
## Each SHA-256 below is the one upstream publishes for the asset in the
## release's `checksums.txt`, and matches the file downloaded and hashed here
## (2026-12-10).
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 0.2.2, built from the project's earlier home (mrtazz/checkmake);
## it differs from the release binaries by release only, not by the command
## it provides.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  CheckmakeVersion = "0.3.2"
  CheckmakeBase = "https://github.com/checkmake/checkmake/releases/download/v" &
    CheckmakeVersion & "/checkmake-v" & CheckmakeVersion & ".linux."

package checkmake:
  provisioning:
    nixPackage "nixpkgs#checkmake", executablePath = "bin/checkmake",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = CheckmakeBase & "amd64",
      sha256 = "e2effb876913f3ee2caef0ba35f6202c5e8a3cd55a077d8d2b9ce2034257b6af",
      archiveType = "raw",
      executablePath = "checkmake",
      packageId = "checkmake@" & CheckmakeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:checkmake@" & CheckmakeVersion &
        ":linux-x86_64:sha256:e2effb876913f3ee2caef0ba35f6202c5e8a3cd55a077d8d2b9ce2034257b6af"

    tarball url = CheckmakeBase & "arm64",
      sha256 = "409167c4abb99407bd232c3bbd351b8a39df57997feafde5a08bddffb0f2dcb4",
      archiveType = "raw",
      executablePath = "checkmake",
      packageId = "checkmake@" & CheckmakeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:checkmake@" & CheckmakeVersion &
        ":linux-aarch64:sha256:409167c4abb99407bd232c3bbd351b8a39df57997feafde5a08bddffb0f2dcb4"
