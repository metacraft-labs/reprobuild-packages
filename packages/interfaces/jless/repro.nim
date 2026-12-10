## jless -- a command-line JSON viewer (PaulJuliusMartinez/jless): a pager
## that folds, searches and navigates JSON and YAML documents.
##
## The canonical identity of the package. Two realizations target it: the
## release archive below, and the from-source recipe
## `packages/source/jless`, which builds the same release.
##
## ## Realizations
##
## Version 0.9.0 (tag `v0.9.0`), the newest release on GitHub and on
## crates.io. The Linux x86_64 archive is
## `jless-v0.9.0-x86_64-unknown-linux-gnu.zip`, with `jless` at the root of
## the zip, so nothing is stripped. Unlike the other text tools in this
## catalog it is a dynamically linked glibc build: its clipboard support
## links `libxcb.so.1`, which the host has to provide at run time. The
## from-source recipe declares that dependency instead of assuming it.
##
## Only the Linux x86_64 archive is pinned here. Upstream publishes no
## checksum file for its release assets; the SHA-256 below was computed over
## the archive as downloaded from the GitHub release (2026-12-10).

import repro_project_dsl

const
  JlessVersion = "0.9.0"
  JlessBase = "https://github.com/PaulJuliusMartinez/jless/releases/download/v" &
    JlessVersion & "/jless-v" & JlessVersion & "-"

package jless:
  provisioning:
    tarball url = JlessBase & "x86_64-unknown-linux-gnu.zip",
      sha256 = "a1e0eb63ef347adc649989ac5c7d2dc896df6d494622b953c86e3a248e733a93",
      archiveType = "zip",
      executablePath = "jless",
      packageId = "jless@" & JlessVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jless@" & JlessVersion &
        ":linux-x86_64:sha256:a1e0eb63ef347adc649989ac5c7d2dc896df6d494622b953c86e3a248e733a93",
      version = JlessVersion
