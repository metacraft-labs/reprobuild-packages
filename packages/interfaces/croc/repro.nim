## croc -- send files and folders between two computers (schollz/croc).
##
## Both computers run `croc`; the sender prints a code phrase, the receiver
## types it, and the transfer is end-to-end encrypted through a relay
## (PAKE-derived keys), so neither side needs an open port.
##
## ## Realizations
##
## Upstream's release archives for 11.7.2, its newest release
## (https://github.com/schollz/croc/releases/tag/v11.7.2):
## `croc_v11.7.2_<Linux|macOS>-<64bit|ARM64>.tar.gz` and
## `croc_v11.7.2_Windows-<64bit|ARM64>.zip`. Each holds `croc` (`croc.exe`
## on Windows) at the archive root beside upstream's `croc-update`
## self-updater, `LICENSE` and `THIRD_PARTY_NOTICES.md`, so nothing is
## stripped and only `croc` is published. The Linux builds are static
## (`CGO_ENABLED=0`).
##
## croc writes files a peer sends, so the pinned release matters: upstream
## records root-scoped extraction of received archives, PAKE-bound session
## keys and authenticated IP exchange as first released in 11.2.5, and the
## rejection of sensitive destination paths in 11.3.6. Earlier releases
## predate those fixes. Upstream still lists one open concern: before a
## receiver accepts, a multi-file transfer is summarized by count and size,
## not listed file by file.
##
## There is no from-source recipe yet: every croc release from 11.2.3 on
## declares `go 1.27.x` in `go.mod`, a newer Go than the catalog provides.
##
## Every SHA-256 below is from upstream's published
## `croc_v11.7.2_checksums.txt`; each archive was downloaded and matched it
## (2026-12-10). Every arm declares its `version`, so a ranged `uses:` line
## (`"croc >=11"`) is offered it.

import repro_project_dsl

const
  CrocVersion* = "11.7.2"
  CrocBase = "https://github.com/schollz/croc/releases/download/v" &
    CrocVersion & "/croc_v" & CrocVersion & "_"

package croc:
  provisioning:
    tarball url = CrocBase & "Windows-64bit.zip",
      sha256 = "d9b334b1d6d192828fc32b3d0e76094c8c30415852a0c4b8c323f52af0a1189f",
      archiveType = "zip",
      executablePath = "croc.exe",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":windows-x86_64:sha256:d9b334b1d6d192828fc32b3d0e76094c8c30415852a0c4b8c323f52af0a1189f"

    tarball url = CrocBase & "Windows-ARM64.zip",
      sha256 = "6029af6e647f29a1c3c1616b87e39d8be0a3d13505f09018adaf0924ea7401a2",
      archiveType = "zip",
      executablePath = "croc.exe",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":windows-aarch64:sha256:6029af6e647f29a1c3c1616b87e39d8be0a3d13505f09018adaf0924ea7401a2"

    tarball url = CrocBase & "Linux-64bit.tar.gz",
      sha256 = "dbd52fdb8095a6a3219fa68775209bf7c98a8531c6b463aadff553f7319e19a7",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":linux-x86_64:sha256:dbd52fdb8095a6a3219fa68775209bf7c98a8531c6b463aadff553f7319e19a7"

    tarball url = CrocBase & "Linux-ARM64.tar.gz",
      sha256 = "b362b86bbaaa9f77b49597457dbb4ede47b74ceabdf6439b5eccaa684c3af0d4",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":linux-aarch64:sha256:b362b86bbaaa9f77b49597457dbb4ede47b74ceabdf6439b5eccaa684c3af0d4"

    tarball url = CrocBase & "macOS-64bit.tar.gz",
      sha256 = "5342f95b75d9f9d499b0df9cc2f809504d20919c03dc7bf26cbee57435192c89",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":macos-x86_64:sha256:5342f95b75d9f9d499b0df9cc2f809504d20919c03dc7bf26cbee57435192c89"

    tarball url = CrocBase & "macOS-ARM64.tar.gz",
      sha256 = "8af72b91a4274654c5465c0d9ba68f908976cb1846ede400cc721e69faba4b41",
      archiveType = "tar.gz",
      executablePath = "croc",
      version = CrocVersion,
      packageId = "croc@" & CrocVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:croc@" & CrocVersion &
        ":macos-aarch64:sha256:8af72b91a4274654c5465c0d9ba68f908976cb1846ede400cc721e69faba4b41"
