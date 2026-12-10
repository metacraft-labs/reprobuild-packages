## hexyl -- a command-line hex viewer with colored output (sharkdp/hexyl).
##
## The canonical identity of the package. Two realizations target it: the
## release archive below, and the from-source recipe
## `packages/source/hexyl`, which builds the same release.
##
## ## Realizations
##
## Version 0.17.0 (tag `v0.17.0`), the newest release on GitHub and on
## crates.io. The Linux x86_64 archive is
## `hexyl-v0.17.0-x86_64-unknown-linux-musl.tar.gz`, a static musl build
## that holds `hexyl`, its man page and the licences under
## `hexyl-v0.17.0-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
## removes.
##
## Only the Linux x86_64 archive is pinned here. Upstream publishes no
## checksum file for its release assets; the SHA-256 below was computed over
## the archive as downloaded from the GitHub release (2026-12-10).

import repro_project_dsl

const
  HexylVersion = "0.17.0"
  HexylBase = "https://github.com/sharkdp/hexyl/releases/download/v" &
    HexylVersion & "/hexyl-v" & HexylVersion & "-"

package hexyl:
  provisioning:
    tarball url = HexylBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "82b374b800cc965f4116b9d5d6a50394945170d4f65b9ef6ced3b82b014de8a6",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "hexyl",
      packageId = "hexyl@" & HexylVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:hexyl@" & HexylVersion &
        ":linux-x86_64:sha256:82b374b800cc965f4116b9d5d6a50394945170d4f65b9ef6ced3b82b014de8a6",
      version = HexylVersion
