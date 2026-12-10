## macchina -- macchina, a fast system-information fetch for the terminal:
## it prints the host's distribution, kernel, uptime, package count, shell,
## terminal, resolution, memory and battery beside an ASCII logo
## (Macchina-CLI/macchina).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 6.4.0, the newest release, which `packages/source/macchina` also
## builds from source -- an alternative realization of one package, not a
## second package.
##
## * Linux x86_64: upstream's static `linux-musl-x86_64` build rather than
##   the glibc one, which links the host's `libsqlite3.so.0` and needs
##   glibc 2.34. The tar.gz holds the `macchina` executable alone at its
##   root, so nothing is stripped.
##
## Only the Linux x86_64 archive is pinned here.
##
## Upstream publishes no checksum file for its release archives. The
## SHA-256 below was computed over the downloaded archive (2026-12-10). The
## archive's executable was not run.

import repro_project_dsl

const
  MacchinaVersion = "6.4.0"
  MacchinaBase =
    "https://github.com/Macchina-CLI/macchina/releases/download/v" &
    MacchinaVersion & "/macchina-v" & MacchinaVersion & "-"

package macchina:
  provisioning:
    tarball url = MacchinaBase & "linux-musl-x86_64.tar.gz",
      sha256 = "d6f7cd376da51d8399c0db72629db9503abec75b51b873807c911080525c4d88",
      archiveType = "tar.gz",
      executablePath = "macchina",
      packageId = "macchina@" & MacchinaVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:macchina@" & MacchinaVersion &
        ":linux-x86_64:sha256:d6f7cd376da51d8399c0db72629db9503abec75b51b873807c911080525c4d88",
      version = MacchinaVersion
