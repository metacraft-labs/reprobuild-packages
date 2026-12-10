## blocky — a DNS proxy and ad-blocker for a local network.
##
## Version 0.36.0, the version the from-source recipe `packages/source/blocky`
## builds (newer releases need Go 1.27, which the catalog's toolchain does not
## have yet). Upstream's Linux archives `blocky_v<version>_Linux_<arch>.tar.gz`
## hold `blocky`, `LICENSE` and `README.md` at the archive root, so nothing is
## stripped. Each SHA-256 below was computed over the downloaded archive and
## matches upstream's `blocky_checksums.txt` for the release (2026-12-10).

import repro_project_dsl

const
  BlockyVersion = "0.36.0"
  BlockyBase = "https://github.com/0xERR0R/blocky/releases/download/v" &
    BlockyVersion & "/blocky_v" & BlockyVersion & "_Linux_"

package blocky:
  provisioning:
    tarball url = BlockyBase & "x86_64.tar.gz",
      sha256 = "92c52187dc9140c683d7fe29ab2ebfb0db398ff66031558212b6aec451891540",
      archiveType = "tar.gz",
      executablePath = "blocky",
      packageId = "blocky@" & BlockyVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:blocky@" & BlockyVersion &
        ":linux-x86_64:sha256:92c52187dc9140c683d7fe29ab2ebfb0db398ff66031558212b6aec451891540",
      version = BlockyVersion

    tarball url = BlockyBase & "arm64.tar.gz",
      sha256 = "cf4050f4b83fbde1e8f16ca2bd3413600f89e3dccb83ead2f9bb87e0282abe0c",
      archiveType = "tar.gz",
      executablePath = "blocky",
      packageId = "blocky@" & BlockyVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:blocky@" & BlockyVersion &
        ":linux-aarch64:sha256:cf4050f4b83fbde1e8f16ca2bd3413600f89e3dccb83ead2f9bb87e0282abe0c",
      version = BlockyVersion
