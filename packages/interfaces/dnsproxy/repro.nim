## dnsproxy — AdGuard's DNS proxy: plain DNS, DoH, DoT, DoQ and DNSCrypt,
## upstream and downstream.
##
## Version 0.86.0, the version the from-source recipe
## `packages/source/dnsproxy` builds (newer releases need Go 1.27, which the
## catalog's toolchain does not have yet). Upstream's Linux archives
## `dnsproxy-linux-<arch>-v<version>.tar.gz` hold `dnsproxy`, `LICENSE`,
## `README.md` and `config.dist.yaml` under `./linux-<arch>/`; nothing is
## stripped and the executable path names that directory. Upstream publishes
## no checksums, so each SHA-256 below was computed over the archive
## downloaded from the GitHub release, twice and independently, on
## 2026-12-10.

import repro_project_dsl

const
  DnsproxyVersion = "0.86.0"
  DnsproxyBase = "https://github.com/AdguardTeam/dnsproxy/releases/download/v" &
    DnsproxyVersion & "/dnsproxy-linux-"

package dnsproxy:
  provisioning:
    tarball url = DnsproxyBase & "amd64-v" & DnsproxyVersion & ".tar.gz",
      sha256 = "17ac43f76ebfcedf547c663f6f31aa70e68b8eb6fc41d2fc37d3bfe21a2ced66",
      archiveType = "tar.gz",
      executablePath = "linux-amd64/dnsproxy",
      packageId = "dnsproxy@" & DnsproxyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dnsproxy@" & DnsproxyVersion &
        ":linux-x86_64:sha256:17ac43f76ebfcedf547c663f6f31aa70e68b8eb6fc41d2fc37d3bfe21a2ced66",
      version = DnsproxyVersion

    tarball url = DnsproxyBase & "arm64-v" & DnsproxyVersion & ".tar.gz",
      sha256 = "eda840d39da0c2777ea2431d3d73407e813e3fc0e411bfe256a9fb4b97d08247",
      archiveType = "tar.gz",
      executablePath = "linux-arm64/dnsproxy",
      packageId = "dnsproxy@" & DnsproxyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dnsproxy@" & DnsproxyVersion &
        ":linux-aarch64:sha256:eda840d39da0c2777ea2431d3d73407e813e3fc0e411bfe256a9fb4b97d08247",
      version = DnsproxyVersion
