## parallel-disk-usage -- walks a directory tree in parallel and draws its
## disk usage as a sorted chart of bars (KSXGitHub/parallel-disk-usage). The
## command is `pdu`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/parallel-disk-usage` builds the same
## release from its crates.io crate; the nixpkgs attribute of the same name
## is `parallel-disk-usage`.
##
## ## Realizations
##
## Upstream's release assets for 0.24.1
## (https://github.com/KSXGitHub/parallel-disk-usage/releases/tag/0.24.1)
## are bare executables named `pdu-<target>` (`.exe` on Windows) with no
## archive around them, so every arm is `archiveType = "raw"` and the
## realize step renames the download to `pdu` (`pdu.exe`).
##
## * Linux x86_64: the static `-unknown-linux-musl` build rather than the
##   glibc one, so the binary runs whatever the host's libc.
## * macOS x86_64: the `-apple-darwin` build.
## * Windows x86_64: the `-pc-windows-msvc` build, which links the C runtime
##   statically and so needs no Visual C++ runtime.
##
## Upstream uploads no Linux aarch64, macOS aarch64 or Windows aarch64
## executable for this release (its checksum file lists an
## `aarch64-apple-darwin` build whose download is missing), so those
## platforms are realized from source only.
##
## Each SHA-256 below was computed over the executable downloaded from the
## GitHub release and matches upstream's `sha256sum.txt` for the release
## (2026-12-10).
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl

const
  PduVersion = "0.24.1"
  PduBase =
    "https://github.com/KSXGitHub/parallel-disk-usage/releases/download/" &
    PduVersion & "/pdu-"

package `parallel-disk-usage`:
  provisioning:
    tarball url = PduBase & "x86_64-unknown-linux-musl",
      sha256 = "733dcf2fa5ebc7a40f0896e40d3378cede7204d0ed6c825722915c28f50b3802",
      archiveType = "raw",
      executablePath = "pdu",
      packageId = "parallel-disk-usage@" & PduVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:parallel-disk-usage@" & PduVersion &
        ":linux-x86_64:sha256:733dcf2fa5ebc7a40f0896e40d3378cede7204d0ed6c825722915c28f50b3802",
      version = PduVersion

    tarball url = PduBase & "x86_64-apple-darwin",
      sha256 = "185488ce9b5d5a5852659a79d4aac709dcc8bf23f8e5069a5d1132db827fed1f",
      archiveType = "raw",
      executablePath = "pdu",
      packageId = "parallel-disk-usage@" & PduVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:parallel-disk-usage@" & PduVersion &
        ":macos-x86_64:sha256:185488ce9b5d5a5852659a79d4aac709dcc8bf23f8e5069a5d1132db827fed1f",
      version = PduVersion

    tarball url = PduBase & "x86_64-pc-windows-msvc.exe",
      sha256 = "affc289834e9666330bad75c7eaf61048f4ade6909e71de57965e5aea53b019a",
      archiveType = "raw",
      executablePath = "pdu.exe",
      packageId = "parallel-disk-usage@" & PduVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:parallel-disk-usage@" & PduVersion &
        ":windows-x86_64:sha256:affc289834e9666330bad75c7eaf61048f4ade6909e71de57965e5aea53b019a",
      version = PduVersion
