## dnsproxy — AdGuard's DNS proxy: plain DNS, DoH, DoT, DoQ and DNSCrypt,
## upstream and downstream.
##
## Version 0.87.1, the newest release. The from-source recipe
## `packages/source/dnsproxy` stays at 0.86.0 until the catalog's `go`
## identity carries Go 1.27, which 0.87.0 and later require; these prebuilt
## arms do not wait for it. Upstream's Linux archives
## `dnsproxy-linux-<arch>-v<version>.tar.gz` hold `dnsproxy`, `LICENSE`,
## `README.md` and `config.dist.yaml` under `./linux-<arch>/`; nothing is
## stripped and the executable path names that directory. Upstream publishes
## no checksums, so each SHA-256 below was computed over the archive
## downloaded from the GitHub release, twice and independently, on
## 2026-12-10.

import repro_project_dsl

const
  DnsproxyVersion = "0.87.1"
  DnsproxyBase = "https://github.com/AdguardTeam/dnsproxy/releases/download/v" &
    DnsproxyVersion & "/dnsproxy-linux-"

package dnsproxy:
  provisioning:
    tarball url = DnsproxyBase & "amd64-v" & DnsproxyVersion & ".tar.gz",
      sha256 = "44dbf6dd02085f669829072abb8af9c4bcc6a3db4f079e4c102a4b3439b6a1bc",
      archiveType = "tar.gz",
      executablePath = "linux-amd64/dnsproxy",
      packageId = "dnsproxy@" & DnsproxyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dnsproxy@" & DnsproxyVersion &
        ":linux-x86_64:sha256:44dbf6dd02085f669829072abb8af9c4bcc6a3db4f079e4c102a4b3439b6a1bc",
      version = DnsproxyVersion

    tarball url = DnsproxyBase & "arm64-v" & DnsproxyVersion & ".tar.gz",
      sha256 = "d4243c1095fc9149037de910c6a2a6a528ae87351d392298d8d96e34c6f5e0ac",
      archiveType = "tar.gz",
      executablePath = "linux-arm64/dnsproxy",
      packageId = "dnsproxy@" & DnsproxyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dnsproxy@" & DnsproxyVersion &
        ":linux-aarch64:sha256:d4243c1095fc9149037de910c6a2a6a528ae87351d392298d8d96e34c6f5e0ac",
      version = DnsproxyVersion
