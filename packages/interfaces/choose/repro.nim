## choose -- a human-friendly and fast alternative to `cut` and
## (sometimes) `awk` (theryangeary/choose).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 1.3.7, upstream's newest release.
##
## Linux x86_64 is upstream's static `choose-x86_64-unknown-linux-musl`, a
## bare executable with no archive around it, so the slice is
## `archiveType = "raw"` and realize renames the download to `choose`.
## Upstream also publishes a glibc build; the static one runs whatever the
## host's libc.
##
## The source recipe `packages/source/choose` builds the same release.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10.
## Upstream publishes no checksum file of its own for it.

import repro_project_dsl

const
  ChooseVersion = "1.3.7"
  ChooseBase = "https://github.com/theryangeary/choose/releases/download/v" &
    ChooseVersion & "/choose-"

package choose:
  provisioning:
    tarball url = ChooseBase & "x86_64-unknown-linux-musl",
      sha256 = "f9958b15b9c5e2ed21162dcd21e514b51a03efc8dcbf730546c3dbef8a2eba2a",
      archiveType = "raw",
      executablePath = "choose",
      packageId = "choose@" & ChooseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:choose@" & ChooseVersion &
        ":linux-x86_64:sha256:f9958b15b9c5e2ed21162dcd21e514b51a03efc8dcbf730546c3dbef8a2eba2a"
