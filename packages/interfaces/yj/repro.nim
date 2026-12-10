## yj -- converts between YAML, TOML, JSON and HCL
## (https://github.com/sclevine/yj).
##
## The canonical identity of the package. `packages/source/yj` builds the
## same 5.1.0 from the upstream tag.
##
## ## Realizations
##
## Upstream's release binaries for 5.1.0
## (https://github.com/sclevine/yj/releases/tag/v5.1.0) are bare
## executables with no archive around them: `yj-linux-<amd64|arm64>`,
## `yj-macos-<amd64|arm64>` and `yj.exe` (Windows x86_64). Every slice is
## therefore `archiveType = "raw"`, and the realize step renames the download
## to the declared `executablePath`. The Linux builds are static. Upstream
## publishes no arm64 Windows build of this release; its 32-bit ARM Linux
## builds have no platform in this catalog.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## Upstream publishes no checksums for its release files. Each SHA-256 below
## was computed over the file downloaded from the GitHub release on
## 2026-12-10.

import repro_project_dsl

const
  YjVersion = "5.1.0"
  YjBase = "https://github.com/sclevine/yj/releases/download/v" &
    YjVersion & "/"

package yj:
  provisioning:
    tarball url = YjBase & "yj-linux-amd64",
      sha256 = "8ce43e40fda9a28221dabc0d7228e2325d1e959cd770487240deb47e02660986",
      archiveType = "raw",
      executablePath = "yj",
      packageId = "yj@" & YjVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:yj@" & YjVersion &
        ":linux-x86_64:sha256:8ce43e40fda9a28221dabc0d7228e2325d1e959cd770487240deb47e02660986",
      version = YjVersion

    tarball url = YjBase & "yj-linux-arm64",
      sha256 = "3456617536fc1c1b78a34d3c171a7eaf6a3a7c634896abd6f1afb3ebec318084",
      archiveType = "raw",
      executablePath = "yj",
      packageId = "yj@" & YjVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:yj@" & YjVersion &
        ":linux-aarch64:sha256:3456617536fc1c1b78a34d3c171a7eaf6a3a7c634896abd6f1afb3ebec318084",
      version = YjVersion

    tarball url = YjBase & "yj-macos-amd64",
      sha256 = "261eedd7fd497930ef4d6793c0f11e8375896ed5f96449b9cdc1506b1c249343",
      archiveType = "raw",
      executablePath = "yj",
      packageId = "yj@" & YjVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:yj@" & YjVersion &
        ":macos-x86_64:sha256:261eedd7fd497930ef4d6793c0f11e8375896ed5f96449b9cdc1506b1c249343",
      version = YjVersion

    tarball url = YjBase & "yj-macos-arm64",
      sha256 = "c8185c694884a01e8aa8f6f5a4b3d34993bd65c3f019de64cf0ea743d1fd038a",
      archiveType = "raw",
      executablePath = "yj",
      packageId = "yj@" & YjVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:yj@" & YjVersion &
        ":macos-aarch64:sha256:c8185c694884a01e8aa8f6f5a4b3d34993bd65c3f019de64cf0ea743d1fd038a",
      version = YjVersion

    tarball url = YjBase & "yj.exe",
      sha256 = "b9a3091fa55ec4afd1b6584dbda8568178d4d22536830c6335c766cebfaaccf2",
      archiveType = "raw",
      executablePath = "yj.exe",
      packageId = "yj@" & YjVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:yj@" & YjVersion &
        ":windows-x86_64:sha256:b9a3091fa55ec4afd1b6584dbda8568178d4d22536830c6335c766cebfaaccf2",
      version = YjVersion
