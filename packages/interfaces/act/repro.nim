## act -- runs GitHub Actions workflows locally (github.com/nektos/act),
## executing each job in a container through the Docker API.
##
## ## Realizations
##
## * Nix: `nixpkgs#act` at the canonical nixpkgs revision, which carries
##   0.2.83 -- an older release than the archive arms below. A `uses:` that
##   names a range above 0.2.83 selects an archive arm.
## * Release archives for 0.2.99
##   (https://github.com/nektos/act/releases/tag/v0.2.99). Each
##   `act_Linux_<arch>.tar.gz` holds `act` at its root beside `LICENSE` and
##   `README.md`, so nothing is stripped. The binaries are static Go
##   programs. Only Linux x86_64 and aarch64 are pinned here.
## * No source recipe yet: 0.2.99's `go.mod` needs Go 1.26.11, newer than any
##   Go the catalog provides, so a from-source realization waits for one.
##
## act needs a reachable Docker (or compatible) daemon to run a job; that is
## a runtime requirement of the workflows it runs, not of the program, so it
## is not declared here.
##
## Every archive arm declares its `version`, because the engine offers an arm
## without one to unranged uses only. The Nix arm has none, like every
## `nixPackage` arm in this catalog: it realizes whatever the pinned nixpkgs
## carries.
##
## Each SHA-256 below is upstream's published checksum for the archive (the
## release's `checksums.txt`), and matches the digest computed over the
## downloaded archive (2026-12-10). The x86_64 binary was run once and
## reported `act version 0.2.99`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  ActVersion = "0.2.99"
  ActBase = "https://github.com/nektos/act/releases/download/v" &
    ActVersion & "/act_"

package act:
  provisioning:
    nixPackage "nixpkgs#act", executablePath = "bin/act",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = ActBase & "Linux_x86_64.tar.gz",
      sha256 = "244abf6b011257ae959be907d618a8243863991020190c9107e151b545e32cdd",
      archiveType = "tar.gz",
      executablePath = "act",
      packageId = "act@" & ActVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:act@" & ActVersion &
        ":linux-x86_64:sha256:244abf6b011257ae959be907d618a8243863991020190c9107e151b545e32cdd",
      version = ActVersion

    tarball url = ActBase & "Linux_arm64.tar.gz",
      sha256 = "e7544abd0d74a06fd63a158a45c0f935c54a3f8759bf4c615034b1eb66d3a950",
      archiveType = "tar.gz",
      executablePath = "act",
      packageId = "act@" & ActVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:act@" & ActVersion &
        ":linux-aarch64:sha256:e7544abd0d74a06fd63a158a45c0f935c54a3f8759bf4c615034b1eb66d3a950",
      version = ActVersion
