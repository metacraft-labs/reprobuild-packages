## dnscontrol — DNSControl, DNS zones as code, pushed to many providers.
##
## Version 4.46.0, the version the from-source recipe
## `packages/source/dnscontrol` builds (every 5.x release needs Go 1.27, which
## the catalog's toolchain does not have yet). Upstream's Linux archives
## `dnscontrol_<version>_linux_<arch>.tar.gz` hold `dnscontrol`, `LICENSE`
## and `README.md` at the archive root, so nothing is stripped. Each SHA-256
## below was computed over the downloaded archive and matches upstream's
## `checksums.txt` for the release (2026-12-10).
##
## ## Toolchain and published advisories of these binaries
##
## Upstream built both binaries with go1.26.5 (their embedded toolchain),
## and both embed the same module versions. OSV (queried 2026-12-14) lists
## 28 advisories for that standard library, all fixed by Go 1.26.12:
##
## * fixed in Go 1.26.6: GO-2026-5026, GO-2026-5942, GO-2026-5972,
##   GO-2026-6088, GO-2026-6089, GO-2026-6090, GO-2026-6091, GO-2026-6218;
## * 1.26.9: GO-2026-6599, GO-2026-6600, GO-2026-6603, GO-2026-6604,
##   GO-2026-6605, GO-2026-6607, GO-2026-6608, GO-2026-6609, GO-2026-6610,
##   GO-2026-6611, GO-2026-6612, GO-2026-6613, GO-2026-6617;
## * 1.26.10: GO-2026-6809; 1.26.11: GO-2026-6859;
## * 1.26.12: GO-2026-7037, GO-2026-7039, GO-2026-7049, GO-2026-7051,
##   GO-2026-7052.
##
## For the modules the binaries embed, OSV lists (its GHSA entries for
## these modules are aliases of the GO IDs below):
##
## * `golang.org/x/net` v0.57.0: GO-2026-6603, GO-2026-6610, GO-2026-6611,
##   GO-2026-6612, GO-2026-6617 (fixed in 0.60.0), GO-2026-6860,
##   GO-2026-6866 (0.62.0), GO-2026-7051 and GO-2026-7052 (0.64.0).
## * `golang.org/x/crypto` v0.54.0: GO-2026-6303 (0.55.0), GO-2026-6354
##   and GO-2026-6355 (0.56.0), and GO-2026-5932 (the unmaintained `openpgp`
##   package).
## * `google.golang.org/grpc` v1.83.0: GO-2026-6348, GO-2026-6441 (fixed in
##   1.83.1) and GO-2026-6443 (1.83.2).
## * `go.opentelemetry.io/otel` v1.44.0: GO-2026-6975, and
##   `go.opentelemetry.io/otel/trace` v1.44.0: GO-2026-6974 (both fixed in
##   1.47.0).
## * `golang.org/x/text` v0.40.0: GO-2026-6629 (0.41.0).
##
## These arms stay at the version the from-source realization
## (`packages/source/dnscontrol`) builds, and carry these advisories until
## they move with it; that header lists what remains when it is built with
## the catalog's newer Go.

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
