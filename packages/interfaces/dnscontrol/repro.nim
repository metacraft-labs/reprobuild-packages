## dnscontrol — DNSControl, DNS zones as code, pushed to many providers.
##
## Version 4.46.0, the version the from-source recipe
## `packages/source/dnscontrol` builds (every 5.x release needs Go 1.27, which
## the catalog's toolchain does not have yet). Upstream's Linux archives
## `dnscontrol_<version>_linux_<arch>.tar.gz` hold `dnscontrol`, `LICENSE`
## and `README.md` at the archive root, so nothing is stripped. Each SHA-256
## below was computed over the downloaded archive and matches upstream's
## `checksums.txt` for the release (2026-12-10). Upstream built both
## binaries with go1.26.5 (their embedded toolchain).

import repro_project_dsl

const
  DnscontrolVersion = "4.46.0"
  DnscontrolBase = "https://github.com/DNSControl/dnscontrol/releases/download/v" &
    DnscontrolVersion & "/dnscontrol_" & DnscontrolVersion & "_linux_"

package dnscontrol:
  provisioning:
    tarball url = DnscontrolBase & "amd64.tar.gz",
      sha256 = "5dc969acec7ae5867ee8a6b6e08827c2144eef6767a219cff612f84416ca58c1",
      archiveType = "tar.gz",
      executablePath = "dnscontrol",
      packageId = "dnscontrol@" & DnscontrolVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dnscontrol@" & DnscontrolVersion &
        ":linux-x86_64:sha256:5dc969acec7ae5867ee8a6b6e08827c2144eef6767a219cff612f84416ca58c1",
      version = DnscontrolVersion

    tarball url = DnscontrolBase & "arm64.tar.gz",
      sha256 = "67eb074eba08dfe6c38cf0295a07e82c3261cce9efe52290bad7b9ca76d5c7ec",
      archiveType = "tar.gz",
      executablePath = "dnscontrol",
      packageId = "dnscontrol@" & DnscontrolVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dnscontrol@" & DnscontrolVersion &
        ":linux-aarch64:sha256:67eb074eba08dfe6c38cf0295a07e82c3261cce9efe52290bad7b9ca76d5c7ec",
      version = DnscontrolVersion
