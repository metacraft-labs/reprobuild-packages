## xh -- a friendly and fast tool for sending HTTP requests
## (ducaale/xh).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 0.26.3, upstream's newest release.
##
## Linux x86_64 is upstream's static `x86_64-unknown-linux-musl` build,
## `xh-v0.26.3-x86_64-unknown-linux-musl.tar.gz`, which holds `xh` under a
## `xh-v0.26.3-x86_64-unknown-linux-musl/` directory beside the man page and
## completions; `stripComponents = 1` removes the directory. It is the only
## Linux x86_64 asset upstream publishes for this release.
##
## The source recipe `packages/source/xh` builds the same release, with
## rustls and without OpenSSL.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10.
## Upstream publishes no checksum file of its own for it.

import repro_project_dsl

const
  XhVersion = "0.26.3"
  XhBase = "https://github.com/ducaale/xh/releases/download/v" &
    XhVersion & "/xh-v" & XhVersion & "-"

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
        ":linux-x86_64:sha256:cbbf53bd76007d57d95e4bed8ba7fb3b7fcec22af4bdfc1ff119cd5de351e74f"
