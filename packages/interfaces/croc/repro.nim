## croc -- send files and folders between two computers (schollz/croc).
##
## Both computers run `croc`; the sender prints a code phrase, the receiver
## types it, and the transfer is end-to-end encrypted through a relay
## (PAKE-derived keys), so neither side needs an open port.
##
## ## Realizations
##
## Upstream's release archives for 11.2.2
## (https://github.com/schollz/croc/releases/tag/v11.2.2):
## `croc_v11.2.2_<Linux|macOS>-<64bit|ARM64>.tar.gz` and
## `croc_v11.2.2_Windows-<64bit|ARM64>.zip`. Each holds `croc` (`croc.exe`
## on Windows) at the archive root beside `LICENSE`, so nothing is stripped.
## The Linux builds are static (`CGO_ENABLED=0`).
##
## Version 11.2.2 is the version the from-source recipe
## `packages/source/croc` builds: the newest release whose `go.mod` the
## catalog's Go toolchain (1.26) satisfies. Every release from 11.2.3 on
## declares `go 1.27.x`.
##
## Every SHA-256 below is from upstream's published
## `croc_v11.2.2_checksums.txt`; each archive was downloaded and matched it
## (2026-12-10). Every arm declares its `version`, so a ranged `uses:` line
## (`"croc >=11"`) is offered it.

import repro_project_dsl

const
  CrocVersion = "11.2.2"
  CrocBase = "https://github.com/schollz/croc/releases/download/v" &
    CrocVersion & "/croc_v" & CrocVersion & "_"

package croc:
  provisioning:
    tarball url = CrocBase & "Windows-64bit.zip",
      sha256 = "09b75eb40ee95ffa7d78131821d4c7996f4299a0b68b345c04802c37e6a5ab02",
      archiveType = "zip",
      executablePath = "croc.exe",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":windows-x86_64:sha256:09b75eb40ee95ffa7d78131821d4c7996f4299a0b68b345c04802c37e6a5ab02"

    tarball url = CrocBase & "Windows-ARM64.zip",
      sha256 = "69ede17f03fc1fa926176838288e3d09304e0d88c649b88087efe1dfecb099d0",
      archiveType = "zip",
      executablePath = "croc.exe",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":windows-aarch64:sha256:69ede17f03fc1fa926176838288e3d09304e0d88c649b88087efe1dfecb099d0"

    tarball url = CrocBase & "Linux-64bit.tar.gz",
      sha256 = "e4a35eb45a71d373f5e2470c1a8ba29fdf7bf1e5e79dc4d54b25ab5524fe0797",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":linux-x86_64:sha256:e4a35eb45a71d373f5e2470c1a8ba29fdf7bf1e5e79dc4d54b25ab5524fe0797"

    tarball url = CrocBase & "Linux-ARM64.tar.gz",
      sha256 = "54f6b1d252189a89c5468acdddc5c266a8156931179ae5ba4a9e16a2764d9290",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":linux-aarch64:sha256:54f6b1d252189a89c5468acdddc5c266a8156931179ae5ba4a9e16a2764d9290"

    tarball url = CrocBase & "macOS-64bit.tar.gz",
      sha256 = "fb7ffa42686eaf5985a69da599b10abe3459d7ad37e5076338c0547fd6fb0ff9",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":macos-x86_64:sha256:fb7ffa42686eaf5985a69da599b10abe3459d7ad37e5076338c0547fd6fb0ff9"

    tarball url = CrocBase & "macOS-ARM64.tar.gz",
      sha256 = "53e35044fcd8c7cba1d8a03821acb3b2c282928715fa9abc69faf190c4317811",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":macos-aarch64:sha256:53e35044fcd8c7cba1d8a03821acb3b2c282928715fa9abc69faf190c4317811"
