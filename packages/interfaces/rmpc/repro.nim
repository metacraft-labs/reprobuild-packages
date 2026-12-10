## rmpc -- rmpc, a terminal client for the Music Player Daemon
## (mierak/rmpc).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Besides the
## release archive below, `packages/source/rmpc` builds the same version
## from its crate.
##
## The release asset is upstream's own for 0.12.0, as its `release.yml`
## workflow names it. Of its two Linux x86_64 builds the static
## `-unknown-linux-musl` one is pinned, so it needs no library from the
## host. The tar.gz holds `./rmpc` at its root beside `man/rmpc.1` and
## `completions/`, so nothing is stripped. Only the Linux x86_64 asset is
## pinned here.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10;
## upstream publishes no checksum file of its own. The archive was listed
## and the executable inspected, not run: a static-pie x86-64 ELF.

import repro_project_dsl

const
  RmpcVersion = "0.12.0"
  RmpcBase = "https://github.com/mierak/rmpc/releases/download/v" &
    RmpcVersion & "/rmpc-v" & RmpcVersion & "-"

package rmpc:
  provisioning:
    tarball url = RmpcBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "f8215e4c46d58b4fafb86a77ffb2a2b504c1e99529796a967a3dd488fe16c981",
      archiveType = "tar.gz",
      executablePath = "rmpc",
      packageId = "rmpc@" & RmpcVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rmpc@" & RmpcVersion &
        ":linux-x86_64:sha256:f8215e4c46d58b4fafb86a77ffb2a2b504c1e99529796a967a3dd488fe16c981",
      version = RmpcVersion
