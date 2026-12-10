## oha -- an HTTP load generator with a live TUI (hatoo/oha).
##
## The canonical identity of the package. The source recipe at
## `packages/source/oha` realizes it from the crates.io release; the slice
## below realizes it from upstream's own Linux x86_64 release binary.
##
## Version 1.17.0 (tag `v1.17.0`), the same release the source recipe
## builds. Upstream publishes `oha-linux-amd64`, a bare statically linked
## executable with no archive around it, so the slice is
## `archiveType = "raw"` and realize names the download `oha`. (The
## `-pgo` variant beside it is the same release built with
## profile-guided optimisation; this slice takes the plain one.) Upstream
## publishes no checksum file for its release assets, so the SHA-256 below
## was computed over the binary downloaded from the release (2026-12-10).
## The binary was not run.

import repro_project_dsl

const
  OhaVersion = "1.17.0"
  OhaBase = "https://github.com/hatoo/oha/releases/download/v" & OhaVersion &
    "/oha-"

package oha:
  provisioning:
    tarball url = OhaBase & "linux-amd64",
      sha256 = "85c6eb98066b8c8bd513b2dd96fafd8f9863249ea653606bae1ca2e3a75c43d2",
      archiveType = "raw",
      executablePath = "oha",
      packageId = "oha@" & OhaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:oha@" & OhaVersion &
        ":linux-x86_64:sha256:85c6eb98066b8c8bd513b2dd96fafd8f9863249ea653606bae1ca2e3a75c43d2"
