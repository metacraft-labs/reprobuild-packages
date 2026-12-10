## procs -- a modern replacement for `ps` (dalance/procs).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 0.14.12, upstream's newest release.
##
## Linux x86_64 is upstream's `procs-v0.14.12-x86_64-linux.zip`, which holds
## a single statically linked `procs` at its root, so nothing is stripped.
##
## The source recipe `packages/source/procs` builds the same release.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10.
## Upstream publishes no checksum file of its own for it.

import repro_project_dsl

const
  ProcsVersion = "0.14.12"
  ProcsBase = "https://github.com/dalance/procs/releases/download/v" &
    ProcsVersion & "/procs-v" & ProcsVersion & "-"

package procs:
  provisioning:
    tarball url = ProcsBase & "x86_64-linux.zip",
      sha256 = "81964faf9d5cd0e9f399d5d0954fb6fe4d4d9f7d3cbec4507633df5a45b11713",
      archiveType = "zip",
      executablePath = "procs",
      packageId = "procs@" & ProcsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:procs@" & ProcsVersion &
        ":linux-x86_64:sha256:81964faf9d5cd0e9f399d5d0954fb6fe4d4d9f7d3cbec4507633df5a45b11713"
