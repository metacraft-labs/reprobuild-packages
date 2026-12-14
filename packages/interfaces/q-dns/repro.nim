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
##
## ## Toolchain and published advisories of these binaries
##
## Upstream built both binaries with go1.25.5 (their embedded toolchain),
## and both embed the same module versions. OSV (queried 2026-12-14) lists
## 53 advisories for that standard library, all fixed by Go 1.26.12:
##
## * fixed in Go 1.25.6: GO-2026-4340, GO-2026-4341, GO-2026-4342;
## * 1.25.7: GO-2026-4337;
## * 1.25.8: GO-2026-4601, GO-2026-4602, GO-2026-4603;
## * 1.25.9: GO-2026-4864, GO-2026-4865, GO-2026-4869, GO-2026-4870,
##   GO-2026-4946, GO-2026-4947;
## * 1.25.10: GO-2026-4918, GO-2026-4971, GO-2026-4976, GO-2026-4977,
##   GO-2026-4980, GO-2026-4981, GO-2026-4982, GO-2026-4986;
## * 1.25.11: GO-2026-5037, GO-2026-5038, GO-2026-5039;
## * 1.25.12: GO-2026-4970, GO-2026-5856;
## * 1.25.13: GO-2026-5026, GO-2026-5972, GO-2026-6088, GO-2026-6089,
##   GO-2026-6090, GO-2026-6091, GO-2026-6218;
## * no Go 1.25 fix; fixed in Go 1.26.9: GO-2026-6599, GO-2026-6600,
##   GO-2026-6603, GO-2026-6604, GO-2026-6605, GO-2026-6607, GO-2026-6608,
##   GO-2026-6609, GO-2026-6610, GO-2026-6611, GO-2026-6612, GO-2026-6613,
##   GO-2026-6617;
## * 1.26.10: GO-2026-6809; 1.26.11: GO-2026-6859;
## * 1.26.12: GO-2026-7037, GO-2026-7039, GO-2026-7049, GO-2026-7051,
##   GO-2026-7052.
##
## For the modules the binaries embed, OSV lists (its GHSA entries for
## these modules are aliases of the GO IDs below):
##
## * `github.com/quic-go/quic-go` v0.59.0: GO-2026-5676 (fixed in 0.59.1).
## * `golang.org/x/crypto` v0.48.0: GO-2026-5005, GO-2026-5006,
##   GO-2026-5013 to GO-2026-5021, GO-2026-5023, GO-2026-5033 (fixed in
##   0.52.0), GO-2026-6303 (0.55.0), GO-2026-6354 and GO-2026-6355 (0.56.0),
##   and GO-2026-5932 (the unmaintained `openpgp` package).
## * `golang.org/x/net` v0.51.0: GO-2026-4918 (0.53.0), GO-2026-5025,
##   GO-2026-5027 to GO-2026-5030 (0.55.0), GO-2026-5942 (0.56.0),
##   GO-2026-5026 (0.57.0), GO-2026-6603, GO-2026-6610, GO-2026-6611,
##   GO-2026-6612, GO-2026-6617 (0.60.0), GO-2026-6860, GO-2026-6866
##   (0.62.0), GO-2026-7051 and GO-2026-7052 (0.64.0).
## * `golang.org/x/sys` v0.41.0: GO-2026-5024 (0.44.0; Windows only).
## * `golang.org/x/text` v0.34.0: GO-2026-5970 (0.39.0) and GO-2026-6629
##   (0.41.0).
##
## No newer upstream release exists, so these arms carry them until one
## does. The from-source realization (`packages/source/q-dns`) builds the
## same release with the catalog's newer Go; its header lists what remains
## there.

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
