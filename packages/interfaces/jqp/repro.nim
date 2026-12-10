## jqp -- a TUI playground for jq queries (noahgorstein/jqp).
##
## ## Realizations
##
## * Nix: `nixpkgs#jqp` at the catalog's shared nixpkgs pin, which carries
##   0.8.0, the version the release archive below and the from-source
##   realization (`packages/source/jqp`, `jqpSource`) pin too.
## * Linux x86_64: upstream's build from the v0.8.0 GitHub release,
##   `jqp_Linux_x86_64.tar.gz`, a static executable (jqp evaluates queries
##   with the Go `gojq` library, so it needs no `jq`). The archive holds
##   `jqp` at its root beside `LICENSE` and `README.md`, so nothing is
##   stripped. Upstream's builds for other platforms are not pinned here.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is upstream's own: it is the line for this asset in the
## `checksums.txt` file published on the same release, and the download
## matched it (2026-12-10).
##
## There is no from-source realization yet.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  JqpVersion = "0.8.0"

package jqp:
  provisioning:
    nixPackage "nixpkgs#jqp", executablePath = "bin/jqp",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/noahgorstein/jqp/releases/download/v" &
        JqpVersion & "/jqp_Linux_x86_64.tar.gz",
      sha256 = "66b2a100ff114a8bbe45a8e6052269fb2f4c61de4edd5ea57b763bf2ec7c6593",
      archiveType = "tar.gz",
      executablePath = "jqp",
      packageId = "jqp@" & JqpVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jqp@" & JqpVersion &
        ":linux-x86_64:sha256:66b2a100ff114a8bbe45a8e6052269fb2f4c61de4edd5ea57b763bf2ec7c6593",
      version = JqpVersion
