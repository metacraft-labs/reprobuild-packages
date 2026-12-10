## sd -- an intuitive find-and-replace CLI (chmln/sd), the everyday
## replacement for `sed s/.../.../` with Rust regex syntax.
##
## The canonical identity of the package. Two realizations target it: the
## release archive below, and the from-source recipe
## `packages/source/sd`, which builds the same release.
##
## ## Realizations
##
## Version 1.1.0 (tag `v1.1.0`, 2026-02-25), the newest release. Upstream
## publishes it as GitHub release archives only; crates.io stops at 1.0.0.
## The Linux x86_64 archive is
## `sd-v1.1.0-x86_64-unknown-linux-musl.tar.gz`, a static musl build that
## holds `sd`, its man page and shell completions under
## `sd-v1.1.0-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
## removes. Upstream's 1.1.0 sources still carry the workspace version
## 1.0.0, so `sd --version` reports `sd 1.0.0` for this release.
##
## Only the Linux x86_64 archive is pinned here. Upstream publishes no
## checksum file for its release assets; the SHA-256 below was computed over
## the archive as downloaded from the GitHub release (2026-12-10).

import repro_project_dsl

const
  SdVersion = "1.1.0"
  SdBase = "https://github.com/chmln/sd/releases/download/v" & SdVersion &
    "/sd-v" & SdVersion & "-"

package sd:
  provisioning:
    tarball url = SdBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "02f00f4777d43e8e95b7b8d49e1a0d6e502fed4b8e79c1c8b8063857a30caa2e",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "sd",
      packageId = "sd@" & SdVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:sd@" & SdVersion &
        ":linux-x86_64:sha256:02f00f4777d43e8e95b7b8d49e1a0d6e502fed4b8e79c1c8b8063857a30caa2e",
      version = SdVersion
