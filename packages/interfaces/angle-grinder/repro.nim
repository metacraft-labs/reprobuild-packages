## angle-grinder -- angle-grinder, which slices, filters and aggregates log
## lines at the command line (rcoh/angle-grinder). Its command is `agrind`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/angle-grinder` builds it from the crates.io
## release, and the nixpkgs attribute of the same name is `angle-grinder`.
##
## The Linux x86_64 archive is upstream's own for the v0.19.6 release,
## `agrind-x86_64-unknown-linux-musl.tar.gz`, a static musl build holding
## `agrind` at the archive's root, so nothing is stripped. Upstream
## publishes no checksum file beside it, so the SHA-256 below was computed
## over the bytes downloaded from that URL (2026-12-10). The v0.19.5
## release has no binaries attached; v0.19.6 was cut from the same sources
## (only the release workflow and one test file differ), so its binary
## reports `ag 0.19.5`. The source recipe explains the version label. Only
## the Linux x86_64 arm is pinned here; upstream's glibc build is the other
## Linux x86_64 asset, and the static one needs no host loader.

import repro_project_dsl

const
  AngleGrinderArchiveVersion = "0.19.6"
  AngleGrinderReleaseBase =
    "https://github.com/rcoh/angle-grinder/releases/download/v" &
    AngleGrinderArchiveVersion & "/agrind-"

package `angle-grinder`:
  provisioning:
    tarball url = AngleGrinderReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "3fef656554c23980fcbe8e140d97e563b7b53b941b748d366b1ac28a0db1e22b",
      archiveType = "tar.gz",
      executablePath = "agrind",
      packageId = "angle-grinder@" & AngleGrinderArchiveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:angle-grinder@" & AngleGrinderArchiveVersion &
        ":linux-x86_64:sha256:3fef656554c23980fcbe8e140d97e563b7b53b941b748d366b1ac28a0db1e22b"
