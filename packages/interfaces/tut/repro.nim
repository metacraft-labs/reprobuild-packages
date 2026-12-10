## tut -- a terminal client for Mastodon with vim-inspired keys
## (RasmusLindroth/tut).
##
## ## Realizations
##
## * Nix: the `tut` attribute of the catalog's pinned nixpkgs, which carries
##   2.0.1, the release `packages/source/tut` builds.
## * Linux x86_64 release binary: upstream's `tut-amd64-static` asset of the
##   2.0.1 GitHub release, a statically linked Go executable published bare,
##   with no archive around it. The slice is `archiveType = "raw"` and the
##   realize step renames the download to the declared `executablePath`,
##   which is what makes it callable as `tut`. Upstream also publishes 386,
##   ARM and arm64 Linux builds, which are not pinned here.
## * From source: `packages/source/tut`.
##
## The binary's SHA-256 was computed over the asset downloaded from the
## GitHub release (2026-12-10) and matches the digest the Arch User
## Repository's `tut-bin` package records for the same asset. Upstream
## publishes no checksum file.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TutVersion = "2.0.1"
  TutBase = "https://github.com/RasmusLindroth/tut/releases/download/" &
    TutVersion & "/tut-"

package tut:
  provisioning:
    nixPackage "nixpkgs#tut", executablePath = "bin/tut",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = TutBase & "amd64-static",
      sha256 = "13f17c4d63cd9376d908aa119711e4df0923264dc4b474e41260f153e9697205",
      archiveType = "raw",
      executablePath = "tut",
      packageId = "tut@" & TutVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:tut@" & TutVersion &
        ":linux-x86_64:sha256:13f17c4d63cd9376d908aa119711e4df0923264dc4b474e41260f153e9697205",
      version = TutVersion
