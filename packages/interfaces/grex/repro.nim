## grex -- grex, the command-line tool that generates a regular expression
## from user-provided test cases (pemistahl/grex).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/grex` builds it from the crates.io release,
## and the nixpkgs attribute of the same name is `grex`.
##
## The Linux x86_64 archive is upstream's own for 1.4.6, as its
## `release.yml` names it: `grex-v1.4.6-x86_64-unknown-linux-musl.tar.gz`, a
## static musl build holding `grex` at the archive's root, so nothing is
## stripped. Upstream publishes no checksum file beside it, so the SHA-256
## below was computed over the bytes downloaded from that URL (2026-12-10).
## That binary was run and reports `grex 1.4.6`. Only the Linux x86_64 arm
## is pinned here.

import repro_project_dsl

const
  GrexArchiveVersion = "1.4.6"
  GrexReleaseBase = "https://github.com/pemistahl/grex/releases/download/v" &
    GrexArchiveVersion & "/grex-v" & GrexArchiveVersion & "-"

package grex:
  provisioning:
    tarball url = GrexReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "8f02f4ebe72d9e3098c646b77f7bc53ec8a8c1fb51ed042db06b739d08e56af8",
      archiveType = "tar.gz",
      executablePath = "grex",
      packageId = "grex@" & GrexArchiveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:grex@" & GrexArchiveVersion &
        ":linux-x86_64:sha256:8f02f4ebe72d9e3098c646b77f7bc53ec8a8c1fb51ed042db06b739d08e56af8"
