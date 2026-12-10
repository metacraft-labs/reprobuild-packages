## serie -- a terminal viewer for a git repository's commit graph
## (https://github.com/lusingander/serie). The command is `serie`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## ## Realizations
##
## `packages/source/serie` builds it from the crates.io release.
##
## Linux x86_64: upstream's release archive for 0.11.1, attached to the
## GitHub release `v0.11.1`. Upstream builds both a glibc and a static musl
## archive; the musl one is pinned, so the command runs whatever the host's
## libc. The archive holds the single file `serie` at its root, so nothing is
## stripped. Upstream publishes no checksum file: the SHA-256 below was
## computed over the archive downloaded from the release on 2026-12-10, and
## two independent downloads gave the same value. Upstream also publishes
## aarch64 Linux and macOS archives, which are not pinned here.

import repro_project_dsl

const
  SerieVersion = "0.11.1"
  SerieBase = "https://github.com/lusingander/serie/releases/download/v" &
    SerieVersion & "/serie-" & SerieVersion & "-"

package serie:
  provisioning:
    tarball url = SerieBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "0b25d6727a2a43f6782a26262ed64f77c86356c3ad805c339451b570def55c86",
      archiveType = "tar.gz",
      executablePath = "serie",
      packageId = "serie@" & SerieVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:serie@" & SerieVersion &
        ":linux-x86_64:sha256:0b25d6727a2a43f6782a26262ed64f77c86356c3ad805c339451b570def55c86",
      version = SerieVersion

  executable serie:
    discard
