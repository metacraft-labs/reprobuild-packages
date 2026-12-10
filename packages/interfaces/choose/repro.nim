## choose -- a human-friendly alternative to `cut` and (sometimes) `awk`
## (theryangeary/choose): picks fields by index or Python-style range.
##
## The canonical identity of the package. Two realizations target it: the
## release binary below, and the from-source recipe
## `packages/source/choose`, which builds the same release.
##
## ## Realizations
##
## Version 1.3.7 (tag `v1.3.7`), the newest release on GitHub and on
## crates.io. Upstream ships bare executables with no archive around them,
## so the Linux x86_64 slice is `archiveType = "raw"`: the static musl build
## `choose-x86_64-unknown-linux-musl`, which the realize step renames to the
## declared `executablePath`.
##
## Only the Linux x86_64 binary is pinned here. Upstream publishes no
## checksum file for its release assets; the SHA-256 below was computed over
## the file as downloaded from the GitHub release (2026-12-10).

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
        ":linux-x86_64:sha256:f9958b15b9c5e2ed21162dcd21e514b51a03efc8dcbf730546c3dbef8a2eba2a",
      version = ChooseVersion
