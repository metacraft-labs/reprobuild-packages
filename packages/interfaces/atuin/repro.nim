## atuin -- shell history in a SQLite database, searchable and optionally
## synced between machines (atuinsh/atuin).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The Nix
## contribution catalog (reprobuild-nix-packages) does not map the nixpkgs
## attribute `atuin` to this name yet. `packages/source/atuin` builds it from source.
##
## Upstream's own Linux x86_64 release archive for 18.27.0 is the static
## `x86_64-unknown-linux-musl` build, `atuin-x86_64-unknown-linux-musl.tar.gz`,
## whose `atuin-x86_64-unknown-linux-musl/` directory holds `atuin` beside
## the licence and changelog. The SHA-256 below is the one upstream
## publishes beside the asset (`<asset>.sha256`, and in the release's
## `sha256.sum`); the downloaded asset matched it (2026-12-10).

import repro_project_dsl

const
  AtuinVersion = "18.27.0"
  AtuinLinuxX8664Sha256 =
    "c6405dd5d6b55b457d158b50f35e8746a731af9b61d1878e340ad43dc5835463"

package atuin:
  provisioning:
    tarball url = "https://github.com/atuinsh/atuin/releases/download/v" &
        AtuinVersion & "/atuin-x86_64-unknown-linux-musl.tar.gz",
      sha256 = AtuinLinuxX8664Sha256,
      archiveType = "tar.gz",
      executablePath = "atuin-x86_64-unknown-linux-musl/atuin",
      version = AtuinVersion,
      packageId = "atuin@" & AtuinVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:atuin@" & AtuinVersion &
        ":linux-x86_64:sha256:" & AtuinLinuxX8664Sha256
