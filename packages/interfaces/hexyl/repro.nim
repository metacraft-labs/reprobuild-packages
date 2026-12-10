## hexyl -- a command-line hex viewer with colored output
## (sharkdp/hexyl).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 0.17.0, upstream's newest release.
##
## Linux x86_64 is upstream's static `x86_64-unknown-linux-musl` build,
## `hexyl-v0.17.0-x86_64-unknown-linux-musl.tar.gz`, which holds `hexyl`
## under a `hexyl-v0.17.0-x86_64-unknown-linux-musl/` directory beside the
## man page and licences; `stripComponents = 1` removes the directory.
## Upstream also publishes a glibc build; the static one runs whatever the
## host's libc.
##
## The source recipe `packages/source/hexyl` builds the same release.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10.
## Upstream publishes no checksum file of its own for it.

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
        ":linux-x86_64:sha256:82b374b800cc965f4116b9d5d6a50394945170d4f65b9ef6ced3b82b014de8a6"
