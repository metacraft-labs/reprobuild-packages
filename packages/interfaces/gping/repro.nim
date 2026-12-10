## gping -- ping, with a latency graph in the terminal (orf/gping).
##
## The canonical identity of the package. The source recipe at
## `packages/source/gping` realizes it from the crates.io release; the slice
## below realizes it from upstream's own Linux x86_64 release archive.
##
## gping runs the host's `ping` (iputils on Linux) and graphs its output, so
## `ping` has to be on `PATH` wherever gping runs.
##
## Version 1.21.0 (tag `gping-v1.21.0`), the same release the source recipe
## builds. The archive `gping-Linux-musl-x86_64.tar.gz` is the static musl
## build; it holds `gping` and `gping.1` at its root, so nothing is
## stripped. Upstream publishes no checksum file for its release assets, so
## the SHA-256 below was computed over the archive downloaded from the
## release (2026-12-10). The binary was not run.

import repro_project_dsl

const
  GpingVersion = "1.21.0"
  GpingBase = "https://github.com/orf/gping/releases/download/gping-v" &
    GpingVersion & "/gping-"

package gping:
  provisioning:
    tarball url = GpingBase & "Linux-musl-x86_64.tar.gz",
      sha256 = "cea59e22f6faf941f054cf0925433a2e3e4e6c42dc5c778b0265279a5056aeec",
      archiveType = "tar.gz",
      executablePath = "gping",
      packageId = "gping@" & GpingVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gping@" & GpingVersion &
        ":linux-x86_64:sha256:cea59e22f6faf941f054cf0925433a2e3e4e6c42dc5c778b0265279a5056aeec"
