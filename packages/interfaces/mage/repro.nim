## mage -- Mage (magefile/mage), a make-like build tool whose targets are Go
## functions in a `magefile.go`.
##
## Mage compiles the magefile with the Go toolchain it finds on PATH (or the
## one `-gocmd` or `$MAGEFILE_GOCMD` names), so running targets needs `go`.
## `mage -version` and `mage -init` do not.
##
## ## Realizations
##
## Upstream's release archive for 1.17.2
## (https://github.com/magefile/mage/releases/tag/v1.17.2) for Linux x86_64,
## `mage_1.17.2_Linux-64bit.tar.gz`. It has no top-level directory: `mage` (a
## static executable) and `LICENSE` sit at its root, so no component is
## stripped. Only Linux x86_64 is pinned; upstream also builds Linux arm64,
## macOS and Windows archives.
##
## The arm declares its `version`, because the engine offers an arm without
## one to unranged uses only.
##
## The SHA-256 below is the one upstream publishes for this asset in
## `mage_1.17.2_checksums.txt`, and it matches the archive downloaded from
## the release (2026-12-10).
##
## `packages/source/mage` builds the same version from upstream's tag
## archive.

import repro_project_dsl

const
  MageVersion = "1.17.2"
  MageBase = "https://github.com/magefile/mage/releases/download/v" &
    MageVersion & "/mage_" & MageVersion & "_"

package mage:
  provisioning:
    tarball url = MageBase & "Linux-64bit.tar.gz",
      sha256 = "b1dd189f5a4d38484176dd5be3b651eb7cbc0b78eaf4bb9715738aa24edec644",
      archiveType = "tar.gz",
      executablePath = "mage",
      packageId = "mage@" & MageVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mage@" & MageVersion &
        ":linux-x86_64:sha256:b1dd189f5a4d38484176dd5be3b651eb7cbc0b78eaf4bb9715738aa24edec644",
      version = MageVersion
