## lazydocker -- a terminal user interface for Docker and Docker Compose
## (jesseduffield/lazydocker).
##
## Version 0.25.2, upstream's latest release (2026-04-19). Two realizations:
##
## * Nix: the `lazydocker` attribute of the catalog's shared nixpkgs pin.
## * Linux x86_64: upstream's `lazydocker_0.25.2_Linux_x86_64.tar.gz`, a
##   statically linked (CGO_ENABLED=0) Go binary at the archive's root beside
##   its licence and README, so nothing is stripped.
##
## Digest source: upstream's `checksums.txt` for the release; the SHA-256
## computed over the downloaded archive (2026-12-10) matches it. The binary
## was run and reported `Version: 0.25.2`.
##
## It talks to a Docker daemon over its socket at run time; the daemon is
## not a dependency of the package.
##
## There is no from-source recipe yet: upstream publishes no source archive
## with its releases.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  LazydockerVersion = "0.25.2"
  LazydockerBase = "https://github.com/jesseduffield/lazydocker/releases/download/v" &
    LazydockerVersion & "/lazydocker_" & LazydockerVersion & "_"

package lazydocker:
  provisioning:
    nixPackage "nixpkgs#lazydocker", executablePath = "bin/lazydocker",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = LazydockerBase & "Linux_x86_64.tar.gz",
      sha256 = "0d9dbfc26068b218e7ed84b104748cadc6e3cf733c0afd35465306fb39b9523c",
      archiveType = "tar.gz",
      executablePath = "lazydocker",
      packageId = "lazydocker@" & LazydockerVersion,
      version = LazydockerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:lazydocker@" & LazydockerVersion &
        ":linux-x86_64:sha256:0d9dbfc26068b218e7ed84b104748cadc6e3cf733c0afd35465306fb39b9523c"
