## smug -- tmux session automation from per-project YAML files
## (ivaaaan/smug).
##
## Realizations:
##
## * Nix: nixpkgs' `smug` at the catalog's shared pin, which resolves an
##   older release (0.3.12); it differs from the archives below by release
##   only, not by the command it provides.
## * Linux x86_64 and aarch64: upstream's own release archives for 0.3.19,
##   the release `packages/source/smug` builds. Each holds the static `smug`
##   executable at its root beside `LICENSE` and `README.md`, so nothing is
##   stripped.
##
## Each SHA-256 below is the one upstream publishes in the release's
## `checksums.txt`; the downloaded archives matched it (2026-12-10).
## Upstream's macOS and Windows builds are not pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  SmugVersion = "0.3.19"
  SmugBase = "https://github.com/ivaaaan/smug/releases/download/v" &
    SmugVersion & "/smug_" & SmugVersion & "_"

package smug:
  provisioning:
    nixPackage "nixpkgs#smug", executablePath = "bin/smug",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = SmugBase & "Linux_x86_64.tar.gz",
      sha256 = "0a877c462a12d3ed7d0d34063707d70be3c2252b6e26f666547c5413e8013ab8",
      archiveType = "tar.gz",
      executablePath = "smug",
      packageId = "smug@" & SmugVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:smug@" & SmugVersion &
        ":linux-x86_64:sha256:0a877c462a12d3ed7d0d34063707d70be3c2252b6e26f666547c5413e8013ab8"

    tarball url = SmugBase & "Linux_arm64.tar.gz",
      sha256 = "be30ee81889da08747fc57538cb473fbe796d6ebfe833fc8484a9ec99f548758",
      archiveType = "tar.gz",
      executablePath = "smug",
      packageId = "smug@" & SmugVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:smug@" & SmugVersion &
        ":linux-aarch64:sha256:be30ee81889da08747fc57538cb473fbe796d6ebfe833fc8484a9ec99f548758"
