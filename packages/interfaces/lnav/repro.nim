## lnav -- the log file navigator (tstack/lnav), which merges log files
## into one time-ordered view and queries them with SQL.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is `packages/source/lnav`.
##
## Version 0.14.1, the latest stable release. Upstream attaches a static
## Linux x86_64 build to the release, `lnav-0.14.1-linux-musl-x86_64.zip`.
## It holds `lnav-0.14.1/lnav` beside the README, the man page and
## `NEWS.md`, so nothing is stripped and the executable path names the
## directory. Upstream publishes no checksum file, so the SHA-256 below was
## computed over the asset downloaded on 2026-12-10. The extracted binary
## was run once and reported `lnav 0.14.1`. Upstream's other release assets
## (Linux aarch64, macOS aarch64, Windows) are not declared here.

import repro_project_dsl

const
  LnavVersion = "0.14.1"
  LnavLinuxX86_64Sha256 =
    "ec1750f0a6962eed6bb85ad4249457894f190e961277c56d69c47eecce9e705e"

package lnav:
  provisioning:
    tarball url = "https://github.com/tstack/lnav/releases/download/v" &
        LnavVersion & "/lnav-" & LnavVersion & "-linux-musl-x86_64.zip",
      sha256 = LnavLinuxX86_64Sha256,
      archiveType = "zip",
      executablePath = "lnav-" & LnavVersion & "/lnav",
      packageId = "lnav@" & LnavVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:lnav@" & LnavVersion &
        ":linux-x86_64:sha256:" & LnavLinuxX86_64Sha256
