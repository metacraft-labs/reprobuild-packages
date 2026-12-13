## dnsproxy — AdGuard's DNS proxy: plain DNS, DoH, DoT, DoQ and DNSCrypt,
## upstream and downstream.
##
## Version 0.87.1, the newest release. Its release notes list, under
## Security, "Fixed potential panics and added a more robust defence against
## them", which 0.86.0 and earlier lack. The notes reference
## GHSA-8xv2-p3c9-j63f for it, but that advisory is not yet published
## (GitHub and OSV return 404 for it as of 2026-12-14).
##
## Upstream's Linux archives
## `dnsproxy-linux-<arch>-v<version>.tar.gz` hold `dnsproxy`, `LICENSE`,
## `README.md` and `config.dist.yaml` under `./linux-<arch>/`; nothing is
## stripped and the executable path names that directory. Upstream publishes
## no checksums, so each SHA-256 below was computed over the archive
## downloaded from the GitHub release, twice and independently, on
## 2026-12-10, and again on 2026-12-13.
##
## There is no from-source realization. 0.87.1 declares `go 1.27.4`
## in `go.mod`, and the catalog's `go` identity stops at Go 1.26.10, so a
## source recipe could only build 0.86.0, which lacks the fix above.
##
## Upstream built the 0.87.1 binaries with go1.27.4 (the binary's embedded
## toolchain version). OSV (queried 2026-12-14) lists, for that standard
## library, GO-2026-7037, GO-2026-7038, GO-2026-7039, GO-2026-7049,
## GO-2026-7051 and GO-2026-7052 (net/http, encoding/json, mime and
## mime/multipart), all fixed in Go 1.27.5. Of the 19 modules both binaries
## embed, OSV lists one: `golang.org/x/net` v0.62.0, with GO-2026-7051 and
## GO-2026-7052 (fixed in 0.64.0). These arms move to the next upstream
## release built with go1.27.5 or later and x/net 0.64.0 or later.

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
