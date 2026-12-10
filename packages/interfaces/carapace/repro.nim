## carapace -- a multi-shell completion engine for bash, zsh, fish,
## nushell and others (carapace-sh/carapace-bin; the command is
## `carapace`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## contribution catalog (reprobuild-nix-packages) does not map the nixpkgs
## attribute `carapace` to this name yet. `packages/source/carapace`
## builds it from source.
##
## Upstream's own Linux x86_64 release archive for 1.8.6 is
## `carapace-bin_1.8.6_linux_amd64.tar.gz`, a static Go executable
## `carapace` at its root beside `LICENSE` and `README.md`, so nothing is
## stripped. The SHA-256 below is the one upstream publishes in
## `carapace-bin_1.8.6_checksums.txt` for the release; the downloaded asset
## matched it (2026-12-10).

import repro_project_dsl

const
  CarapaceVersion = "1.8.6"
  CarapaceLinuxX8664Sha256 =
    "d9e4b66ff3085a92637baa77f5543f3e1d1344414e0c1086871e9cd4645532ae"

package carapace:
  provisioning:
    tarball url = "https://github.com/carapace-sh/carapace-bin/releases/download/v" &
        CarapaceVersion & "/carapace-bin_" & CarapaceVersion &
        "_linux_amd64.tar.gz",
      sha256 = CarapaceLinuxX8664Sha256,
      archiveType = "tar.gz",
      executablePath = "carapace",
      version = CarapaceVersion,
      packageId = "carapace@" & CarapaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:carapace@" & CarapaceVersion &
        ":linux-x86_64:sha256:" & CarapaceLinuxX8664Sha256
