## jd -- diffs and patches JSON and YAML values
## (https://github.com/josephburnett/jd).
##
## The canonical identity of the package. `packages/source/jd` builds the
## same 2.5.0 from the upstream tag.
##
## ## Realizations
##
## Upstream's release binaries for 2.5.0
## (https://github.com/josephburnett/jd/releases/tag/v2.5.0) are bare
## executables with no archive around them:
## `jd-<amd64|arm64>-<linux|darwin>` and `jd-<amd64|arm64>-windows.exe`.
## Every slice is therefore `archiveType = "raw"`, and the realize step
## renames the download to the declared `executablePath`. The Linux builds
## are static. Its riscv64 Linux build has no platform in this catalog.
##
## Upstream builds these with its web UI embedded (`-tags include_web`, the
## `-port` flag); the source recipe builds without it, as Nixpkgs does,
## because the UI's WebAssembly bundle is generated and not in the tag.
## The diff, patch and output formats are the same either way.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## Upstream publishes no checksums for its release files. Each SHA-256 below
## was computed over the file downloaded from the GitHub release on
## 2026-12-10.

import repro_project_dsl

const
  JdVersion = "2.5.0"
  JdBase = "https://github.com/josephburnett/jd/releases/download/v" &
    JdVersion & "/jd-"

package jd:
  provisioning:
    tarball url = JdBase & "amd64-linux",
      sha256 = "785dbbb8af613269539de952f7444f66f7cfbeb886c037495c4f0b2c3680db27",
      archiveType = "raw",
      executablePath = "jd",
      packageId = "jd@" & JdVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jd@" & JdVersion &
        ":linux-x86_64:sha256:785dbbb8af613269539de952f7444f66f7cfbeb886c037495c4f0b2c3680db27",
      version = JdVersion

    tarball url = JdBase & "arm64-linux",
      sha256 = "3c45a7b95a0fa7e0fd0dbeb65e02a40ba46078d9b27129b3455b8f7f650d3a80",
      archiveType = "raw",
      executablePath = "jd",
      packageId = "jd@" & JdVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:jd@" & JdVersion &
        ":linux-aarch64:sha256:3c45a7b95a0fa7e0fd0dbeb65e02a40ba46078d9b27129b3455b8f7f650d3a80",
      version = JdVersion

    tarball url = JdBase & "amd64-darwin",
      sha256 = "8d9842a654c90842fca6f14fff18c29c9b28ca04867afce0f18ee390fa467c7e",
      archiveType = "raw",
      executablePath = "jd",
      packageId = "jd@" & JdVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:jd@" & JdVersion &
        ":macos-x86_64:sha256:8d9842a654c90842fca6f14fff18c29c9b28ca04867afce0f18ee390fa467c7e",
      version = JdVersion

    tarball url = JdBase & "arm64-darwin",
      sha256 = "ff8d095f9b5cacfac2cf54c30b227b6535dabd1b6cc41dfe1a4bb4784136835c",
      archiveType = "raw",
      executablePath = "jd",
      packageId = "jd@" & JdVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:jd@" & JdVersion &
        ":macos-aarch64:sha256:ff8d095f9b5cacfac2cf54c30b227b6535dabd1b6cc41dfe1a4bb4784136835c",
      version = JdVersion

    tarball url = JdBase & "amd64-windows.exe",
      sha256 = "08e078258477b3d981bdfc40987f824f825135d612c90c4f5fdce63fc69f949d",
      archiveType = "raw",
      executablePath = "jd.exe",
      packageId = "jd@" & JdVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:jd@" & JdVersion &
        ":windows-x86_64:sha256:08e078258477b3d981bdfc40987f824f825135d612c90c4f5fdce63fc69f949d",
      version = JdVersion

    tarball url = JdBase & "arm64-windows.exe",
      sha256 = "e6da231d4c3bf4df14cfefe153d5765553cc3a2efe3efaebbe4c2a8820d8c4e5",
      archiveType = "raw",
      executablePath = "jd.exe",
      packageId = "jd@" & JdVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:jd@" & JdVersion &
        ":windows-aarch64:sha256:e6da231d4c3bf4df14cfefe153d5765553cc3a2efe3efaebbe4c2a8820d8c4e5",
      version = JdVersion
