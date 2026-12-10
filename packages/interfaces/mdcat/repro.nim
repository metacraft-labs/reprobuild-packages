## mdcat — renders Markdown in the terminal.
##
## The original repository (swsnr/mdcat) is archived; development continues
## at BIRSAx2/mdcat, which publishes the releases this file pins.
##
## Version 2.20.2 (tag `mdcat-2.20.2`), the same release the source recipe
## `packages/source/mdcat` builds. Upstream publishes BLAKE2b checksums
## (`B2SUMS.txt`), not SHA-256. Each SHA-256 below was computed over the asset
## downloaded from the GitHub release (2026-12-10), after its BLAKE2b sum
## matched upstream's `B2SUMS.txt`. The binaries were not run here.
##
## Upstream builds glibc Linux binaries for x86_64 and aarch64 and an MSVC
## Windows build for x86_64; it publishes no macOS build. The Linux tarballs
## hold `mdcat-2.20.2-<target>/mdcat`, hence one component of strip; the
## Windows zip holds `mdcat.exe` at its root. The Linux binaries link the
## host's `libssl.so.3`, `libcrypto.so.3`, `libz.so.1` and glibc 2.39 or
## newer, so they run only where the host provides those.
##
## There is no Nix arm: the pinned nixpkgs carries mdcat 2.7.1.

import repro_project_dsl

const
  MdcatVersion = "2.20.2"
  MdcatBase = "https://github.com/BIRSAx2/mdcat/releases/download/mdcat-" &
    MdcatVersion & "/mdcat-" & MdcatVersion & "-"

package mdcat:
  provisioning:
    tarball url = MdcatBase & "x86_64-unknown-linux-gnu.tar.gz",
      sha256 = "ffbecf6fd68645b9324c6a6c1471b67fc895631f9481744b5a2acbd5faa47cef",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "mdcat",
      packageId = "mdcat@" & MdcatVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mdcat@" & MdcatVersion &
        ":linux-x86_64:sha256:ffbecf6fd68645b9324c6a6c1471b67fc895631f9481744b5a2acbd5faa47cef",
      version = MdcatVersion

    tarball url = MdcatBase & "aarch64-unknown-linux-gnu.tar.gz",
      sha256 = "bebf5cb055269cfeee4b93702fe7bbc6fe183943c7b4f11bec115b8e734254c3",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "mdcat",
      packageId = "mdcat@" & MdcatVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:mdcat@" & MdcatVersion &
        ":linux-aarch64:sha256:bebf5cb055269cfeee4b93702fe7bbc6fe183943c7b4f11bec115b8e734254c3",
      version = MdcatVersion

    tarball url = MdcatBase & "x86_64-pc-windows-msvc.zip",
      sha256 = "0c4cdcb02a468881633db46337476bf50fa45609b53f427d0535e47888b7b97c",
      archiveType = "zip",
      executablePath = "mdcat.exe",
      packageId = "mdcat@" & MdcatVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:mdcat@" & MdcatVersion &
        ":windows-x86_64:sha256:0c4cdcb02a468881633db46337476bf50fa45609b53f427d0535e47888b7b97c",
      version = MdcatVersion
