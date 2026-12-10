## bandwhich -- per-process, per-connection bandwidth use in the terminal
## (imsnif/bandwhich).
##
## The canonical identity of the package. The source recipe at
## `packages/source/bandwhich` realizes it from the crates.io release; the
## slice below realizes it from upstream's own Linux x86_64 release archive.
##
## bandwhich sniffs through a raw packet socket, so it needs `CAP_NET_RAW`
## and `CAP_NET_ADMIN` (or root) at run time. Granting those belongs to the
## system that installs it.
##
## Version 0.23.1 (tag `v0.23.1`), the same release the source recipe
## builds. The archive `bandwhich-v0.23.1-x86_64-unknown-linux-musl.tar.gz`
## is the static musl build; it holds `bandwhich` at its root beside an
## `assets/` directory (man page and completions), so nothing is stripped.
## Upstream publishes no checksum file for its release assets, so the
## SHA-256 below was computed over the archive downloaded from the release
## (2026-12-10). The binary was not run.

import repro_project_dsl

const
  BandwhichVersion = "0.23.1"
  BandwhichBase = "https://github.com/imsnif/bandwhich/releases/download/v" &
    BandwhichVersion & "/bandwhich-v" & BandwhichVersion & "-"

package bandwhich:
  provisioning:
    tarball url = BandwhichBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "fec93e01c393cd3ef8aa168a675dffb8fa4841d5fd93390b5d14f238ae29e59c",
      archiveType = "tar.gz",
      executablePath = "bandwhich",
      packageId = "bandwhich@" & BandwhichVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:bandwhich@" & BandwhichVersion &
        ":linux-x86_64:sha256:fec93e01c393cd3ef8aa168a675dffb8fa4841d5fd93390b5d14f238ae29e59c"
