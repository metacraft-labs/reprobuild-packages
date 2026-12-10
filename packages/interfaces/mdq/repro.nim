## mdq -- select and filter parts of Markdown documents, like jq does for
## JSON (yshavit/mdq).
##
## The release assets are upstream's own for 0.10.0, as its
## `list-targets.yml` and `build-release.yml` workflows name them:
##
## * Linux x86_64: `mdq-linux-x64-musl.tar.gz`, the static musl build, rather
##   than `mdq-linux-x64.tar.gz`, which links glibc (2.30 or newer)
##   dynamically.
## * macOS aarch64: `mdq-macos-arm64.tar.gz`.
## * Windows x86_64: `mdq-windows-x64.zip`, an `x86_64-pc-windows-gnu` build.
##
## Upstream builds nothing for Linux aarch64, macOS x86_64 or Windows aarch64.
## Each archive holds the executable alone at its root, so nothing is
## stripped.
##
## Version 0.10.0, the latest release (tag `v0.10.0`, 2026-03-22), and the
## version the from-source recipe `packages/source/mdq` builds.
##
## Upstream publishes no checksum file. Each SHA-256 below was computed over
## the asset downloaded from the GitHub release (2026-12-10). The binaries
## were not run here.
##
## There is no Nix arm: the catalog's pinned nixpkgs carries mdq 0.9.0, and an
## arm of another version would make the realization a consumer happened to
## get visible in `mdq --version`.
##
## Every arm declares its `version`, because the engine offers an arm without
## one only to a `uses:` that names no version range.

import repro_project_dsl

const
  MdqVersion = "0.10.0"
  MdqBase = "https://github.com/yshavit/mdq/releases/download/v" &
    MdqVersion & "/mdq-"

package mdq:
  provisioning:
    tarball url = MdqBase & "linux-x64-musl.tar.gz",
      sha256 = "673ed676382f54a21e4381d845236c776b2b71ed8dc1cc3e92cf6d66a39edb07",
      archiveType = "tar.gz",
      executablePath = "mdq",
      packageId = "mdq@" & MdqVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mdq@" & MdqVersion &
        ":linux-x86_64:sha256:673ed676382f54a21e4381d845236c776b2b71ed8dc1cc3e92cf6d66a39edb07",
      version = MdqVersion

    tarball url = MdqBase & "macos-arm64.tar.gz",
      sha256 = "e5bcc6ec66c01b6cdda68e15dc8d4fcbc5d6c6d8cf417fb25b0d75d0a660360f",
      archiveType = "tar.gz",
      executablePath = "mdq",
      packageId = "mdq@" & MdqVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:mdq@" & MdqVersion &
        ":macos-aarch64:sha256:e5bcc6ec66c01b6cdda68e15dc8d4fcbc5d6c6d8cf417fb25b0d75d0a660360f",
      version = MdqVersion

    tarball url = MdqBase & "windows-x64.zip",
      sha256 = "5df1bb8b31be594faea2ecea8195c981800acd5753203a25bed332c3dbdf3811",
      archiveType = "zip",
      executablePath = "mdq.exe",
      packageId = "mdq@" & MdqVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:mdq@" & MdqVersion &
        ":windows-x86_64:sha256:5df1bb8b31be594faea2ecea8195c981800acd5753203a25bed332c3dbdf3811",
      version = MdqVersion
