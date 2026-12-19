## dufs -- a file server for a directory, with uploads, search, WebDAV
## and access control (sigoden/dufs).
##
## ## Realizations
##
## Upstream's release archives for 0.47.0
## (https://github.com/sigoden/dufs/releases/tag/v0.47.0):
## `dufs-v0.47.0-<rust target>.tar.gz`, and `.zip` on Windows. Each holds
## only `dufs` (`dufs.exe`) at the archive root, so nothing is stripped. The
## Linux arms are the static `-unknown-linux-musl` builds.
##
## Version 0.47.0, the version the from-source recipe `packages/source/dufs`
## builds.
##
## Upstream publishes no checksums. Each SHA-256 below was computed over the
## archive downloaded from the GitHub release (2026-12-10). Every arm
## declares its `version`, so a ranged `uses:` line is offered it.

import repro_project_dsl

const
  DufsVersion = "0.47.0"
  DufsBase = "https://github.com/sigoden/dufs/releases/download/v" &
    DufsVersion & "/dufs-v" & DufsVersion & "-"

package dufs:
  provisioning:
    tarball url = DufsBase & "x86_64-pc-windows-msvc.zip",
      sha256 = "39a000b70de423b7200f17099fa734cb6e154d8c6ef6a7d4ec9b2961cb66d0f1",
      archiveType = "zip",
      executablePath = "dufs.exe",
      version = DufsVersion,
      packageId = "dufs@" & DufsVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:dufs@" & DufsVersion &
        ":windows-x86_64:sha256:39a000b70de423b7200f17099fa734cb6e154d8c6ef6a7d4ec9b2961cb66d0f1"

    tarball url = DufsBase & "aarch64-pc-windows-msvc.zip",
      sha256 = "bc7ce886b90c1954c3973eb0439cd189c8532c53ed93d122f7a8c572c9ecb063",
      archiveType = "zip",
      executablePath = "dufs.exe",
      version = DufsVersion,
      packageId = "dufs@" & DufsVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:dufs@" & DufsVersion &
        ":windows-aarch64:sha256:bc7ce886b90c1954c3973eb0439cd189c8532c53ed93d122f7a8c572c9ecb063"

    tarball url = DufsBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "c715c44b195f6133ca0f47e6fdc8d6015ec64b7fd9ac8e1c578ca23a92206aa4",
      archiveType = "tar.gz",
      executablePath = "dufs",
      version = DufsVersion,
      packageId = "dufs@" & DufsVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dufs@" & DufsVersion &
        ":linux-x86_64:sha256:c715c44b195f6133ca0f47e6fdc8d6015ec64b7fd9ac8e1c578ca23a92206aa4"

    tarball url = DufsBase & "aarch64-unknown-linux-musl.tar.gz",
      sha256 = "faf1c961ad47c5d636b14956b6279e1278453517cd5d3c274d21d522b495800a",
      archiveType = "tar.gz",
      executablePath = "dufs",
      version = DufsVersion,
      packageId = "dufs@" & DufsVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dufs@" & DufsVersion &
        ":linux-aarch64:sha256:faf1c961ad47c5d636b14956b6279e1278453517cd5d3c274d21d522b495800a"

    tarball url = DufsBase & "x86_64-apple-darwin.tar.gz",
      sha256 = "f7df8da364ea46aefbc456855ac44bbfbbd05972ab99f966d09e2b4541d55039",
      archiveType = "tar.gz",
      executablePath = "dufs",
      version = DufsVersion,
      packageId = "dufs@" & DufsVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:dufs@" & DufsVersion &
        ":macos-x86_64:sha256:f7df8da364ea46aefbc456855ac44bbfbbd05972ab99f966d09e2b4541d55039"

    tarball url = DufsBase & "aarch64-apple-darwin.tar.gz",
      sha256 = "8a9dd5f67f1d32e5808ca3cf1b5499322cd48d2cc82562b1984b49ebaef331ee",
      archiveType = "tar.gz",
      executablePath = "dufs",
      version = DufsVersion,
      packageId = "dufs@" & DufsVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:dufs@" & DufsVersion &
        ":macos-aarch64:sha256:8a9dd5f67f1d32e5808ca3cf1b5499322cd48d2cc82562b1984b49ebaef331ee"
