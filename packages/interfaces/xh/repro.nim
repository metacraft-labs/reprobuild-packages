## xh -- a friendly and fast tool for sending HTTP requests (ducaale/xh),
## with HTTPie's command-line syntax.
##
## The canonical identity of the package. Two realizations target it: the
## release archive below, and the from-source recipe `packages/source/xh`,
## which builds the same release.
##
## ## Realizations
##
## Version 0.26.3 (tag `v0.26.3`), the newest release on GitHub and on
## crates.io. The Linux x86_64 archive is
## `xh-v0.26.3-x86_64-unknown-linux-musl.tar.gz`, a static musl build that
## holds `xh`, its man page and shell completions under
## `xh-v0.26.3-x86_64-unknown-linux-musl/`, which `stripComponents = 1`
## removes. Upstream builds it with its default features, so it speaks TLS
## through rustls and links no OpenSSL.
##
## Only the Linux x86_64 archive is pinned here. Upstream publishes no
## checksum file for its release assets; the SHA-256 below was computed over
## the archive as downloaded from the GitHub release (2026-12-10).

import repro_project_dsl

const
  XhVersion = "0.26.3"
  XhBase = "https://github.com/ducaale/xh/releases/download/v" & XhVersion &
    "/xh-v" & XhVersion & "-"

package xh:
  provisioning:
    tarball url = XhBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "cbbf53bd76007d57d95e4bed8ba7fb3b7fcec22af4bdfc1ff119cd5de351e74f",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "xh",
      packageId = "xh@" & XhVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:xh@" & XhVersion &
        ":linux-x86_64:sha256:cbbf53bd76007d57d95e4bed8ba7fb3b7fcec22af4bdfc1ff119cd5de351e74f",
      version = XhVersion
