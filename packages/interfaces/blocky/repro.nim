## blocky — a DNS proxy and ad-blocker for a local network.
##
## Version 0.38.0, the newest release. The from-source recipe
## `packages/source/blocky` stays at 0.36.0 until the catalog's `go` identity
## carries Go 1.27, which 0.37.0 and later require; these prebuilt arms do
## not wait for it. Upstream's Linux archives `blocky_v<version>_Linux_<arch>.tar.gz`
## hold `blocky`, `LICENSE` and `README.md` at the archive root, so nothing is
## stripped. Each SHA-256 below was computed over the downloaded archive and
## matches upstream's `blocky_checksums.txt` for the release (2026-12-10).

import repro_project_dsl

const
  BlockyVersion = "0.38.0"
  BlockyBase = "https://github.com/0xERR0R/blocky/releases/download/v" &
    BlockyVersion & "/blocky_v" & BlockyVersion & "_Linux_"

package blocky:
  provisioning:
    tarball url = BlockyBase & "x86_64.tar.gz",
      sha256 = "22811303e06de7b6ae8f4144e7016cfcd2a22e2248aa5c03cc288f702d369536",
      archiveType = "tar.gz",
      executablePath = "blocky",
      packageId = "blocky@" & BlockyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:blocky@" & BlockyVersion &
        ":linux-x86_64:sha256:22811303e06de7b6ae8f4144e7016cfcd2a22e2248aa5c03cc288f702d369536",
      version = BlockyVersion

    tarball url = BlockyBase & "arm64.tar.gz",
      sha256 = "15fe80c1fd4136efa7a5066787720bd0a4d170465a7d15be0d7cde30ace11fd2",
      archiveType = "tar.gz",
      executablePath = "blocky",
      packageId = "blocky@" & BlockyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:blocky@" & BlockyVersion &
        ":linux-aarch64:sha256:15fe80c1fd4136efa7a5066787720bd0a4d170465a7d15be0d7cde30ace11fd2",
      version = BlockyVersion
