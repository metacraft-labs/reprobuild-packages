## dyff -- a semantic diff for YAML and JSON documents
## (https://github.com/homeport/dyff).
##
## The canonical identity of the package. `packages/source/dyff` builds the
## same 1.12.0 from the upstream tag.
##
## ## Realizations
##
## Upstream's release archives for 1.12.0
## (https://github.com/homeport/dyff/releases/tag/v1.12.0):
## `dyff_1.12.0_<darwin|linux|windows>_<amd64|arm64>.tar.gz`, Windows
## included. Each holds `dyff` (`dyff.exe` on Windows), `LICENSE` and
## `README.md` at its root, so nothing is stripped. The Linux builds are
## static.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## Each SHA-256 below was computed over the archive downloaded from the
## GitHub release on 2026-12-10 and matches upstream's `checksums.txt` for
## the release.

import repro_project_dsl

const
  DyffVersion = "1.12.0"
  DyffBase = "https://github.com/homeport/dyff/releases/download/v" &
    DyffVersion & "/dyff_" & DyffVersion & "_"

package dyff:
  provisioning:
    tarball url = DyffBase & "linux_amd64.tar.gz",
      sha256 = "50b43017a7474c2216694d0b5387439488a1d3c2b5eefe1674cd0e5c18bc0316",
      archiveType = "tar.gz",
      executablePath = "dyff",
      packageId = "dyff@" & DyffVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dyff@" & DyffVersion &
        ":linux-x86_64:sha256:50b43017a7474c2216694d0b5387439488a1d3c2b5eefe1674cd0e5c18bc0316",
      version = DyffVersion

    tarball url = DyffBase & "linux_arm64.tar.gz",
      sha256 = "c9710f57940306abc1e34e2bf1a1ba94e6a92c543cde4e5dfaea169ded06e832",
      archiveType = "tar.gz",
      executablePath = "dyff",
      packageId = "dyff@" & DyffVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dyff@" & DyffVersion &
        ":linux-aarch64:sha256:c9710f57940306abc1e34e2bf1a1ba94e6a92c543cde4e5dfaea169ded06e832",
      version = DyffVersion

    tarball url = DyffBase & "darwin_amd64.tar.gz",
      sha256 = "f791c83f055cc651c8a2f70894b51461594bc6f41f2876168cc72d4bb81abc91",
      archiveType = "tar.gz",
      executablePath = "dyff",
      packageId = "dyff@" & DyffVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:dyff@" & DyffVersion &
        ":macos-x86_64:sha256:f791c83f055cc651c8a2f70894b51461594bc6f41f2876168cc72d4bb81abc91",
      version = DyffVersion

    tarball url = DyffBase & "darwin_arm64.tar.gz",
      sha256 = "3c1bbefb44ec92675c9fc1349a102a41d2568f294fd1fd4e468dc0804944040f",
      archiveType = "tar.gz",
      executablePath = "dyff",
      packageId = "dyff@" & DyffVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:dyff@" & DyffVersion &
        ":macos-aarch64:sha256:3c1bbefb44ec92675c9fc1349a102a41d2568f294fd1fd4e468dc0804944040f",
      version = DyffVersion

    tarball url = DyffBase & "windows_amd64.tar.gz",
      sha256 = "63d237debecd0188287df4de01ded6dbede28ee15a616d5eeaf061c0cdd9a394",
      archiveType = "tar.gz",
      executablePath = "dyff.exe",
      packageId = "dyff@" & DyffVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:dyff@" & DyffVersion &
        ":windows-x86_64:sha256:63d237debecd0188287df4de01ded6dbede28ee15a616d5eeaf061c0cdd9a394",
      version = DyffVersion

    tarball url = DyffBase & "windows_arm64.tar.gz",
      sha256 = "9b5acc2a9d7fefd5e8160e2ab667676eb1a4649dbc2907bccd3656f77bdfbe1d",
      archiveType = "tar.gz",
      executablePath = "dyff.exe",
      packageId = "dyff@" & DyffVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:dyff@" & DyffVersion &
        ":windows-aarch64:sha256:9b5acc2a9d7fefd5e8160e2ab667676eb1a4649dbc2907bccd3656f77bdfbe1d",
      version = DyffVersion
