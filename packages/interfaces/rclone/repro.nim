## rclone -- syncs files and directories to and from cloud storage
## (rclone/rclone).
##
## Provisioned from upstream's release archives for 1.76.1
## (https://github.com/rclone/rclone/releases/tag/v1.76.1). The
## from-source recipe `packages/source/rclone` builds the same release from
## upstream's source tarball: an alternative realization of this package,
## not a second package.
##
## ## Realizations
##
## * Linux x86_64 and aarch64: `rclone-v1.76.1-linux-<arch>.zip`.
## * macOS x86_64 and aarch64: `rclone-v1.76.1-osx-<arch>.zip`.
## * Windows x86_64 and aarch64: `rclone-v1.76.1-windows-<arch>.zip`.
##
## Every archive holds `rclone` (`rclone.exe` on Windows) beside its manual
## and licence under one `rclone-v1.76.1-<os>-<arch>/` directory, which
## `stripComponents = 1` removes. The Linux builds are static (cgo off).
## Upstream's `.deb` and `.rpm` packages of the same builds are not pinned.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## ## Digests
##
## Each SHA-256 below is upstream's own, from the release's `SHA256SUMS`
## (a clearsigned list; the signature was not checked). Each archive was
## downloaded on 2026-12-10 and matched it. Not built here: these are
## upstream's prebuilt archives. The Linux x86_64 executable answered
## `rclone --version` with `rclone v1.76.1`.

import repro_project_dsl

const
  RcloneVersion = "1.76.1"
  RcloneBase = "https://github.com/rclone/rclone/releases/download/v" &
    RcloneVersion & "/rclone-v" & RcloneVersion & "-"

package rclone:
  provisioning:
    tarball url = RcloneBase & "linux-amd64.zip",
      sha256 = "76e009a1d5d9325eeec3f9e0f6140c48f7b06a8cc66cec4d8ce8f1024ffa6c31",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "rclone",
      packageId = "rclone@" & RcloneVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rclone@" & RcloneVersion &
        ":linux-x86_64:sha256:76e009a1d5d9325eeec3f9e0f6140c48f7b06a8cc66cec4d8ce8f1024ffa6c31",
      version = RcloneVersion

    tarball url = RcloneBase & "linux-arm64.zip",
      sha256 = "3eef4b7ed3f71f9d8c37ab63939caafb35f61441819bb91c53b4ce5c1181c698",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "rclone",
      packageId = "rclone@" & RcloneVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:rclone@" & RcloneVersion &
        ":linux-aarch64:sha256:3eef4b7ed3f71f9d8c37ab63939caafb35f61441819bb91c53b4ce5c1181c698",
      version = RcloneVersion

    tarball url = RcloneBase & "osx-amd64.zip",
      sha256 = "e87e6578a46f1f4fc6c47f06cc998b738c6ef4499ead8409f1a85fef63386213",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "rclone",
      packageId = "rclone@" & RcloneVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:rclone@" & RcloneVersion &
        ":macos-x86_64:sha256:e87e6578a46f1f4fc6c47f06cc998b738c6ef4499ead8409f1a85fef63386213",
      version = RcloneVersion

    tarball url = RcloneBase & "osx-arm64.zip",
      sha256 = "f8a11796fca19cf93e8f2ea9975c63ce976b48975af3f3ccf734441479eac292",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "rclone",
      packageId = "rclone@" & RcloneVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:rclone@" & RcloneVersion &
        ":macos-aarch64:sha256:f8a11796fca19cf93e8f2ea9975c63ce976b48975af3f3ccf734441479eac292",
      version = RcloneVersion

    tarball url = RcloneBase & "windows-amd64.zip",
      sha256 = "dd427474e0cdb8bf1461c742340c893f153ec7bede92e5c1c80659248ec1dfa8",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "rclone.exe",
      packageId = "rclone@" & RcloneVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:rclone@" & RcloneVersion &
        ":windows-x86_64:sha256:dd427474e0cdb8bf1461c742340c893f153ec7bede92e5c1c80659248ec1dfa8",
      version = RcloneVersion

    tarball url = RcloneBase & "windows-arm64.zip",
      sha256 = "66b5f01604aa913284689a6b0c1111523c4d8317d47650232cf995a9fe50f805",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "rclone.exe",
      packageId = "rclone@" & RcloneVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:rclone@" & RcloneVersion &
        ":windows-aarch64:sha256:66b5f01604aa913284689a6b0c1111523c4d8317d47650232cf995a9fe50f805",
      version = RcloneVersion
