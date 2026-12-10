## fq -- jq for binary formats: decodes media containers, executables,
## network captures, archives and many more formats, and queries them with
## jq's language (https://github.com/wader/fq).
##
## The canonical identity of the package. `packages/source/fq` builds the
## same 0.18.0 from the upstream tag.
##
## ## Realizations
##
## Upstream's release archives for 0.18.0
## (https://github.com/wader/fq/releases/tag/v0.18.0):
## `fq_0.18.0_linux_<arch>.tar.gz` and `fq_0.18.0_<macos|windows>_<arch>.zip`
## for `amd64` and `arm64`. Each holds the bare `fq` (`fq.exe` on Windows)
## at its root, so nothing is stripped. The Linux builds are static.
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.
##
## Each SHA-256 below was computed over the archive downloaded from the
## GitHub release on 2026-12-10 and matches upstream's `checksums.txt` for
## the release.

import repro_project_dsl

const
  FqVersion = "0.18.0"
  FqBase = "https://github.com/wader/fq/releases/download/v" & FqVersion &
    "/fq_" & FqVersion & "_"

package fq:
  provisioning:
    tarball url = FqBase & "linux_amd64.tar.gz",
      sha256 = "07d9407c0cde116f6d9244b5d477a4570c917fef33d6e77c46ed58a38bf5e2b3",
      archiveType = "tar.gz",
      executablePath = "fq",
      packageId = "fq@" & FqVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fq@" & FqVersion &
        ":linux-x86_64:sha256:07d9407c0cde116f6d9244b5d477a4570c917fef33d6e77c46ed58a38bf5e2b3",
      version = FqVersion

    tarball url = FqBase & "linux_arm64.tar.gz",
      sha256 = "761f857a583c404646701272baa3e7b67ffa961bafd7e325fec184990eeb024f",
      archiveType = "tar.gz",
      executablePath = "fq",
      packageId = "fq@" & FqVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:fq@" & FqVersion &
        ":linux-aarch64:sha256:761f857a583c404646701272baa3e7b67ffa961bafd7e325fec184990eeb024f",
      version = FqVersion

    tarball url = FqBase & "macos_amd64.zip",
      sha256 = "743cd7527691cd7ab1bdb536b397d226e2775416771f17594075540acd2c017c",
      archiveType = "zip",
      executablePath = "fq",
      packageId = "fq@" & FqVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:fq@" & FqVersion &
        ":macos-x86_64:sha256:743cd7527691cd7ab1bdb536b397d226e2775416771f17594075540acd2c017c",
      version = FqVersion

    tarball url = FqBase & "macos_arm64.zip",
      sha256 = "93fc660e455d2f4a64a82555b0b9406fd7bc177a5f9fe3cd638d03e883078cdd",
      archiveType = "zip",
      executablePath = "fq",
      packageId = "fq@" & FqVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:fq@" & FqVersion &
        ":macos-aarch64:sha256:93fc660e455d2f4a64a82555b0b9406fd7bc177a5f9fe3cd638d03e883078cdd",
      version = FqVersion

    tarball url = FqBase & "windows_amd64.zip",
      sha256 = "b255a2f2716a25132607f235e6cb564659ad037eb8bf48d60815edd82f21758d",
      archiveType = "zip",
      executablePath = "fq.exe",
      packageId = "fq@" & FqVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:fq@" & FqVersion &
        ":windows-x86_64:sha256:b255a2f2716a25132607f235e6cb564659ad037eb8bf48d60815edd82f21758d",
      version = FqVersion

    tarball url = FqBase & "windows_arm64.zip",
      sha256 = "420ea5bec0d9e6a5edffbc3d87a3763aa3ac71b756aa5e66a39e8d460a028f12",
      archiveType = "zip",
      executablePath = "fq.exe",
      packageId = "fq@" & FqVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:fq@" & FqVersion &
        ":windows-aarch64:sha256:420ea5bec0d9e6a5edffbc3d87a3763aa3ac71b756aa5e66a39e8d460a028f12",
      version = FqVersion
