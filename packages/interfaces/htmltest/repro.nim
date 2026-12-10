## htmltest -- checks a generated static site (wjdp/htmltest): runs the
## HTML output through checks for broken links, images and script
## references, missing alt text and the like, with or without the network.
##
## ## Realizations
##
## Upstream's release archives for 0.17.0
## (https://github.com/wjdp/htmltest/releases/tag/v0.17.0), named
## `htmltest_0.17.0_<os>_<arch>`, where `<os>` is `linux`, `macos` or
## `windows`: `.tar.gz` for Linux and macOS, `.zip` for Windows, each for
## x86_64 and arm64. Each holds `htmltest` (`htmltest.exe` on Windows) at
## its root beside `README.md`, so nothing is stripped. The binaries are
## static Go programs.
##
## Every arm declares its `version`, so a ranged use (`"htmltest >=0.17"`)
## can select it. nixpkgs packages the same version as `htmltest`.
##
## Each SHA-256 below was computed over the archive downloaded from the
## GitHub release and matches upstream's `htmltest_0.17.0_checksums.txt`
## for the release (2026-12-10). `packages/source/htmltest` builds the same
## version from its tag.

import repro_project_dsl

const
  HtmltestVersion = "0.17.0"
  HtmltestBase = "https://github.com/wjdp/htmltest/releases/download/v" &
    HtmltestVersion & "/htmltest_" & HtmltestVersion & "_"

package htmltest:
  provisioning:
    tarball url = HtmltestBase & "linux_amd64.tar.gz",
      sha256 = "775c597ee74899d6002cd2d93076f897f4ba68686bceabe2e5d72e84c57bc0fb",
      archiveType = "tar.gz",
      executablePath = "htmltest",
      packageId = "htmltest@" & HtmltestVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:htmltest@" & HtmltestVersion &
        ":linux-x86_64:sha256:775c597ee74899d6002cd2d93076f897f4ba68686bceabe2e5d72e84c57bc0fb",
      version = HtmltestVersion

    tarball url = HtmltestBase & "linux_arm64.tar.gz",
      sha256 = "00fa138c94a8821e6fc62ba0089ab3d7be5e0eee5ffbba9c3c33daa3d37ad1fd",
      archiveType = "tar.gz",
      executablePath = "htmltest",
      packageId = "htmltest@" & HtmltestVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:htmltest@" & HtmltestVersion &
        ":linux-aarch64:sha256:00fa138c94a8821e6fc62ba0089ab3d7be5e0eee5ffbba9c3c33daa3d37ad1fd",
      version = HtmltestVersion

    tarball url = HtmltestBase & "macos_amd64.tar.gz",
      sha256 = "4f1d152bac18ae6d7416ee5cf7216e6bc49fc2f7c49c6766ddb4c70a94e33094",
      archiveType = "tar.gz",
      executablePath = "htmltest",
      packageId = "htmltest@" & HtmltestVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:htmltest@" & HtmltestVersion &
        ":macos-x86_64:sha256:4f1d152bac18ae6d7416ee5cf7216e6bc49fc2f7c49c6766ddb4c70a94e33094",
      version = HtmltestVersion

    tarball url = HtmltestBase & "macos_arm64.tar.gz",
      sha256 = "67e02740750905dda3673ef781ee6a47cc9dd21d2261ac5eed91dcede9c3d761",
      archiveType = "tar.gz",
      executablePath = "htmltest",
      packageId = "htmltest@" & HtmltestVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:htmltest@" & HtmltestVersion &
        ":macos-aarch64:sha256:67e02740750905dda3673ef781ee6a47cc9dd21d2261ac5eed91dcede9c3d761",
      version = HtmltestVersion

    tarball url = HtmltestBase & "windows_amd64.zip",
      sha256 = "8cb2844bb40664d43f319d832dcb9820027a43be77b4cf74ec31b9fa167edec6",
      archiveType = "zip",
      executablePath = "htmltest.exe",
      packageId = "htmltest@" & HtmltestVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:htmltest@" & HtmltestVersion &
        ":windows-x86_64:sha256:8cb2844bb40664d43f319d832dcb9820027a43be77b4cf74ec31b9fa167edec6",
      version = HtmltestVersion

    tarball url = HtmltestBase & "windows_arm64.zip",
      sha256 = "639493ccc9710c79b9d9c080badbb8e12b43a6605d2bbc4a6093501fc7c0f13d",
      archiveType = "zip",
      executablePath = "htmltest.exe",
      packageId = "htmltest@" & HtmltestVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:htmltest@" & HtmltestVersion &
        ":windows-aarch64:sha256:639493ccc9710c79b9d9c080badbb8e12b43a6605d2bbc4a6093501fc7c0f13d",
      version = HtmltestVersion
