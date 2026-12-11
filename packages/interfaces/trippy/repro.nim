## trippy -- a traceroute and ping TUI (fujiapple852/trippy); the command is
## `trip`.
##
## The canonical identity of the package. The source recipe at
## `packages/source/trippy` realizes it from the crates.io release; the slice
## below realizes it from upstream's own Linux x86_64 release archive.
##
## `trip` opens raw sockets, so it needs `CAP_NET_RAW` (or root) at run
## time; its `-u`/`--unprivileged` mode is macOS-only in 0.13, so it does
## not avoid this on Linux. Granting that belongs to the system that
## installs it.
##
## Version 0.13.0 (tag `0.13.0`), the same release the source recipe
## builds. The archive `trippy-0.13.0-x86_64-unknown-linux-musl.tar.gz` is
## the static musl build; it wraps `trip` in one
## `trippy-0.13.0-x86_64-unknown-linux-musl/` directory, which
## `stripComponents = 1` removes. Upstream publishes no checksum file for
## its release assets, so the SHA-256 below was computed over the archive
## downloaded from the release (2026-12-10). The binary was not run.

import repro_project_dsl

const
  TrippyVersion = "0.13.0"
  TrippyBase = "https://github.com/fujiapple852/trippy/releases/download/" &
    TrippyVersion & "/trippy-" & TrippyVersion & "-"

package trippy:
  provisioning:
    tarball url = TrippyBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "aa2b7b2a0773f3cc04da691100419049950b690fe3736d25e24ac955b63d6056",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "trip",
      packageId = "trippy@" & TrippyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:trippy@" & TrippyVersion &
        ":linux-x86_64:sha256:aa2b7b2a0773f3cc04da691100419049950b690fe3736d25e24ac955b63d6056"
