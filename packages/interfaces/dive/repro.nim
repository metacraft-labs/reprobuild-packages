## dive -- explore a container image layer by layer and see what each one
## adds, changes and wastes (wagoodman/dive).
##
## `dive <image>` reads the image from Docker (the default), from Podman
## (`--source podman`, by running the `podman` CLI) or from a saved archive
## (`--source docker-archive`); `dive version` needs neither.
##
## Version 0.13.1, the latest upstream release and the version the pinned
## nixpkgs carries. The from-source recipe `packages/source/dive` builds the
## same release.
##
## The release assets are upstream's GoReleaser archives: a `tar.gz` per Unix
## platform and a `zip` for Windows, each holding the executable at its root
## beside the changelog, licence and readme, so nothing is stripped. They are
## static, cgo-free builds. Each SHA-256 below is the one upstream publishes
## in the release's `dive_0.13.1_checksums.txt`, and matches the bytes
## downloaded (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DiveInterfaceVersion = "0.13.1"
  DiveReleaseBase = "https://github.com/wagoodman/dive/releases/download/v" &
    DiveInterfaceVersion & "/dive_" & DiveInterfaceVersion & "_"

package dive:
  provisioning:
    nixPackage "nixpkgs#dive", executablePath = "bin/dive",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = DiveReleaseBase & "linux_amd64.tar.gz",
      sha256 = "0970549eb4a306f8825a84145a2534153badb4d7dcf3febd1967c706367c3d0e",
      archiveType = "tar.gz",
      executablePath = "dive",
      version = DiveInterfaceVersion,
      packageId = "dive@" & DiveInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dive@" & DiveInterfaceVersion &
        ":linux-x86_64:sha256:0970549eb4a306f8825a84145a2534153badb4d7dcf3febd1967c706367c3d0e"

    tarball url = DiveReleaseBase & "linux_arm64.tar.gz",
      sha256 = "2fcd2cf20f634ccdb41efac44048b204bfc867c115641f37a7420693ed480a18",
      archiveType = "tar.gz",
      executablePath = "dive",
      version = DiveInterfaceVersion,
      packageId = "dive@" & DiveInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dive@" & DiveInterfaceVersion &
        ":linux-aarch64:sha256:2fcd2cf20f634ccdb41efac44048b204bfc867c115641f37a7420693ed480a18"

    tarball url = DiveReleaseBase & "darwin_amd64.tar.gz",
      sha256 = "04e4c1bac21be3aef99799cf0e470149a072ea4786be50718aa846cd13746523",
      archiveType = "tar.gz",
      executablePath = "dive",
      version = DiveInterfaceVersion,
      packageId = "dive@" & DiveInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:dive@" & DiveInterfaceVersion &
        ":macos-x86_64:sha256:04e4c1bac21be3aef99799cf0e470149a072ea4786be50718aa846cd13746523"

    tarball url = DiveReleaseBase & "darwin_arm64.tar.gz",
      sha256 = "38b7fa95a13e7f4d0b3060c875fe7427c2a0613ecff674bb45156eb34bca0b09",
      archiveType = "tar.gz",
      executablePath = "dive",
      version = DiveInterfaceVersion,
      packageId = "dive@" & DiveInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:dive@" & DiveInterfaceVersion &
        ":macos-aarch64:sha256:38b7fa95a13e7f4d0b3060c875fe7427c2a0613ecff674bb45156eb34bca0b09"

    tarball url = DiveReleaseBase & "windows_amd64.zip",
      sha256 = "3e764ff28c7b89f4da679deac80483249fbbae3a1d512c103d54609eec09086a",
      archiveType = "zip",
      executablePath = "dive.exe",
      version = DiveInterfaceVersion,
      packageId = "dive@" & DiveInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:dive@" & DiveInterfaceVersion &
        ":windows-x86_64:sha256:3e764ff28c7b89f4da679deac80483249fbbae3a1d512c103d54609eec09086a"

    tarball url = DiveReleaseBase & "windows_arm64.zip",
      sha256 = "de298f2edeffeac3e4c715eb516eab8075b50a7c8fce28194f730f2a384d4dc9",
      archiveType = "zip",
      executablePath = "dive.exe",
      version = DiveInterfaceVersion,
      packageId = "dive@" & DiveInterfaceVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:dive@" & DiveInterfaceVersion &
        ":windows-aarch64:sha256:de298f2edeffeac3e4c715eb516eab8075b50a7c8fce28194f730f2a384d4dc9"
