## xan -- the CSV magician (medialab/xan): slices, joins, aggregates and
## plots CSV files from the command line. The maintained successor of xsv.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/xan` builds the same version from its crates.io
## crate.
##
## ## Realizations
##
## Upstream's release archive for 0.61.0
## (https://github.com/medialab/xan/releases/tag/0.61.0), as its
## `release.yml` workflow names it (taiki-e/upload-rust-binary-action):
## `xan-x86_64-unknown-linux-musl.tar.gz`, the static musl build rather than
## the glibc one, so the binary runs whatever the host's libc. It holds `xan`
## at its root and nothing else, so nothing is stripped. Only Linux x86_64 is
## pinned here; upstream also publishes Linux aarch64, macOS and Windows
## builds.
##
## The arm declares its `version`, because the engine offers an arm without
## one only to uses that name no version range.
##
## The SHA-256 below was computed over the downloaded archive and matches the
## `xan-x86_64-unknown-linux-musl.sha256` file upstream publishes beside it
## (2026-12-10). The archive's listing was checked (one entry, `xan`, a
## static-pie x86-64 ELF); the binary was not run here.

import repro_project_dsl

const
  XanReleaseVersion = "0.61.0"
  XanReleaseBase = "https://github.com/medialab/xan/releases/download/" &
    XanReleaseVersion & "/xan-"

package xan:
  provisioning:
    tarball url = XanReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "04e4bb7da4345a9e39cd64b1c91c5b48eab9986b0e53981d425fe0ddd6019dae",
      archiveType = "tar.gz",
      executablePath = "xan",
      packageId = "xan@" & XanReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:xan@" & XanReleaseVersion &
        ":linux-x86_64:sha256:04e4bb7da4345a9e39cd64b1c91c5b48eab9986b0e53981d425fe0ddd6019dae",
      version = XanReleaseVersion
