## duplicacy -- duplicacy, the lock-free deduplicating backup tool (the
## command-line edition).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Upstream publishes each release as bare, statically linked executables
## with no archive around them, so both slices below are
## `archiveType = "raw"`, and the realize step renames the versioned
## download to the declared `executablePath`, `duplicacy`.
##
## Version 3.3.1 (2026-11-17), upstream's latest release. Upstream publishes
## no checksums and no signatures for its executables; each SHA-256 below
## was computed over the downloaded file (2026-12-10).
##
## duplicacy is not open source. Its licence (`LICENSE.md`, Acrosync LLC)
## makes the command-line edition free for personal use and for commercial
## trials, and requires a paid per-computer licence for other commercial use
## of `duplicacy backup`; restoring and managing backups need none. A profile
## that installs it accepts those terms.
##
## No from-source recipe builds it yet: upstream's only source release is the
## GitHub tag archive, for which no checksum is published.

import repro_project_dsl

const
  DuplicacyVersion = "3.3.1"
  DuplicacyBase = "https://github.com/gilbertchen/duplicacy/releases/download/v" &
    DuplicacyVersion & "/duplicacy_"

package duplicacy:
  provisioning:
    tarball url = DuplicacyBase & "linux_x64_" & DuplicacyVersion,
      sha256 = "3ab76827dded13cf935a1886216145e6316b74fbe981e4cb4b298db8fa01c117",
      archiveType = "raw",
      executablePath = "duplicacy",
      packageId = "duplicacy@" & DuplicacyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:duplicacy@" & DuplicacyVersion &
        ":linux-x86_64:sha256:3ab76827dded13cf935a1886216145e6316b74fbe981e4cb4b298db8fa01c117",
      version = DuplicacyVersion

    tarball url = DuplicacyBase & "linux_arm64_" & DuplicacyVersion,
      sha256 = "7f6db2c7fc2322f33b960ea714f166f199a148155e4b5cd6ad8958768c3f7757",
      archiveType = "raw",
      executablePath = "duplicacy",
      packageId = "duplicacy@" & DuplicacyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:duplicacy@" & DuplicacyVersion &
        ":linux-aarch64:sha256:7f6db2c7fc2322f33b960ea714f166f199a148155e4b5cd6ad8958768c3f7757",
      version = DuplicacyVersion
