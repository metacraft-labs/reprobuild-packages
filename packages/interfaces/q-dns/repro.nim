## q-dns — `q`, the command-line DNS client from natesales/q (UDP, TCP, DoT,
## DoH, DoQ and ODoH).
##
## The package is `q-dns` because `q` alone names nothing a reader can place;
## the executable is `q`.
##
## Version 0.19.12, the version the from-source recipe `packages/source/q-dns`
## builds. Upstream's Linux archives `q_<version>_linux_<arch>.tar.gz` hold
## `q`, `LICENSE` and `README.md` at the archive root, so nothing is stripped.
## Each SHA-256 below was computed over the downloaded archive and matches
## upstream's `q_0.19.12_checksums.txt` for the release (2026-12-10).
## Upstream built both binaries with go1.25.5 (their embedded toolchain).

import repro_project_dsl

const
  QDnsVersion = "0.19.12"
  QDnsBase = "https://github.com/natesales/q/releases/download/v" &
    QDnsVersion & "/q_" & QDnsVersion & "_"

package `q-dns`:
  provisioning:
    tarball url = QDnsBase & "linux_amd64.tar.gz",
      sha256 = "4adfaa55594a68d8aec60348aaa6345d5232701a1c05ac144ad3fd12dc291f7a",
      archiveType = "tar.gz",
      executablePath = "q",
      packageId = "q-dns@" & QDnsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:q-dns@" & QDnsVersion &
        ":linux-x86_64:sha256:4adfaa55594a68d8aec60348aaa6345d5232701a1c05ac144ad3fd12dc291f7a",
      version = QDnsVersion

    tarball url = QDnsBase & "linux_arm64.tar.gz",
      sha256 = "ac7de2a6aef215789eb077d55c3ada001e2a0c4f858fc8492e95820d8f499ef5",
      archiveType = "tar.gz",
      executablePath = "q",
      packageId = "q-dns@" & QDnsVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:q-dns@" & QDnsVersion &
        ":linux-aarch64:sha256:ac7de2a6aef215789eb077d55c3ada001e2a0c4f858fc8492e95820d8f499ef5",
      version = QDnsVersion
