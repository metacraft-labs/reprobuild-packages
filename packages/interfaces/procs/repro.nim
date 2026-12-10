## procs -- a modern replacement for `ps` (dalance/procs), with colored,
## searchable output and per-process TCP/UDP ports and I/O throughput.
##
## The canonical identity of the package. Two realizations target it: the
## release archive below, and the from-source recipe
## `packages/source/procs`, which builds the same release.
##
## ## Realizations
##
## Version 0.14.12 (tag `v0.14.12`), the newest release on GitHub and on
## crates.io. The Linux x86_64 archive is `procs-v0.14.12-x86_64-linux.zip`,
## a static musl build with `procs` at the root of the zip, so nothing is
## stripped.
##
## Only the Linux x86_64 archive is pinned here. Upstream publishes no
## checksum file for its release assets; the SHA-256 below was computed over
## the archive as downloaded from the GitHub release (2026-12-10).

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
        ":linux-x86_64:sha256:81964faf9d5cd0e9f399d5d0954fb6fe4d4d9f7d3cbec4507633df5a45b11713",
      version = ProcsVersion
