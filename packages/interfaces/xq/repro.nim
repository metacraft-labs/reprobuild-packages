## xq -- the XML and HTML beautifier and content extractor
## (sibprogrammer/xq): pretty-prints XML and HTML and queries them with
## XPath or CSS selectors, the way `jq` does JSON.
##
## The name is shared with other programs, so it is worth saying which one
## this is. Homebrew's `xq` is this program; nixpkgs packages it as
## `xq-xml`, and its `xq` attribute is a different program (a jq clone for
## JSON), so `nixpkgs#xq` would realize the wrong command. That is why this
## definition has no Nix realization.
##
## ## Realizations
##
## Upstream's release archives for 1.5.1
## (https://github.com/sibprogrammer/xq/releases/tag/v1.5.1), named
## `xq_1.5.1_<os>_<arch>`: `.tar.gz` for Linux and macOS (x86_64 and
## arm64), `.zip` for Windows x86_64. Each holds `xq` (`xq.exe` on Windows)
## at its root beside `LICENSE` and `README.md`, so nothing is stripped.
## The binaries are static Go programs. Upstream publishes no Windows arm64
## build.
##
## Every arm declares its `version`, so a ranged use (`"xq >=1.5"`) can
## select it.
##
## Each SHA-256 below was computed over the archive downloaded from the
## GitHub release and matches upstream's `checksums.txt` for the release
## (2026-12-10). `packages/source/xq` builds the same version from its tag.

import repro_project_dsl

const
  XqVersion = "1.5.1"
  XqBase = "https://github.com/sibprogrammer/xq/releases/download/v" &
    XqVersion & "/xq_" & XqVersion & "_"

package xq:
  provisioning:
    tarball url = XqBase & "linux_amd64.tar.gz",
      sha256 = "40ec8915ca3809bc6cdd75eeacdeb8e31276f82bdaca1bfa0b4a5260d8416414",
      archiveType = "tar.gz",
      executablePath = "xq",
      packageId = "xq@" & XqVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:xq@" & XqVersion &
        ":linux-x86_64:sha256:40ec8915ca3809bc6cdd75eeacdeb8e31276f82bdaca1bfa0b4a5260d8416414",
      version = XqVersion

    tarball url = XqBase & "linux_arm64.tar.gz",
      sha256 = "e69e382c6fb7c39457a0cbd7b088970cf0dced47c15c01596c78a403560289ca",
      archiveType = "tar.gz",
      executablePath = "xq",
      packageId = "xq@" & XqVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:xq@" & XqVersion &
        ":linux-aarch64:sha256:e69e382c6fb7c39457a0cbd7b088970cf0dced47c15c01596c78a403560289ca",
      version = XqVersion

    tarball url = XqBase & "darwin_amd64.tar.gz",
      sha256 = "7b8ddc308695ffca431c41c5bfc750dd5e32e6363c6964199246fbe7fef2ca68",
      archiveType = "tar.gz",
      executablePath = "xq",
      packageId = "xq@" & XqVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:xq@" & XqVersion &
        ":macos-x86_64:sha256:7b8ddc308695ffca431c41c5bfc750dd5e32e6363c6964199246fbe7fef2ca68",
      version = XqVersion

    tarball url = XqBase & "darwin_arm64.tar.gz",
      sha256 = "855af44281b8892d237c3860b4e387c0f6ef20f4ff2e0d3fb8a7b81008408ac4",
      archiveType = "tar.gz",
      executablePath = "xq",
      packageId = "xq@" & XqVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:xq@" & XqVersion &
        ":macos-aarch64:sha256:855af44281b8892d237c3860b4e387c0f6ef20f4ff2e0d3fb8a7b81008408ac4",
      version = XqVersion

    tarball url = XqBase & "windows_amd64.zip",
      sha256 = "52ba9baba2bb74ea7711232419b2185cd046c8482a8e31c7f3cf942db4f94121",
      archiveType = "zip",
      executablePath = "xq.exe",
      packageId = "xq@" & XqVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:xq@" & XqVersion &
        ":windows-x86_64:sha256:52ba9baba2bb74ea7711232419b2185cd046c8482a8e31c7f3cf942db4f94121",
      version = XqVersion
