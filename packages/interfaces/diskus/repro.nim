## diskus -- a minimal, fast alternative to `du -sh` that walks a directory
## tree in parallel and prints the total size (sharkdp/diskus).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/diskus` builds the same release from its
## crates.io crate; the nixpkgs attribute of the same name is `diskus`.
##
## ## Realizations
##
## Upstream's release archives for 0.9.0
## (https://github.com/sharkdp/diskus/releases/tag/v0.9.0), named
## `diskus-v0.9.0-<target>.tar.gz`, and `.zip` for Windows. Each holds
## `diskus` (`diskus.exe` on Windows), the man page `diskus.1`, the README,
## both licence files and the changelog under `diskus-v0.9.0-<target>/`,
## which `stripComponents = 1` removes.
##
## * Linux x86_64: the static `-unknown-linux-musl` build rather than the
##   glibc one, so the binary runs whatever the host's libc.
## * Linux aarch64: upstream builds `-unknown-linux-gnu` only, dynamically
##   linked against glibc 2.17 or newer.
## * macOS x86_64 and aarch64: the `-apple-darwin` builds.
## * Windows x86_64: the `-pc-windows-gnu` build rather than the msvc one,
##   because it needs only the C runtime Windows 10 ships (UCRT), where the
##   msvc build also needs the Visual C++ runtime. Upstream builds no
##   Windows aarch64.
##
## Upstream publishes no checksums, so each SHA-256 below was computed over
## the archive downloaded from the GitHub release (2026-12-10).
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl

const
  DiskusVersion = "0.9.0"
  DiskusBase = "https://github.com/sharkdp/diskus/releases/download/v" &
    DiskusVersion & "/diskus-v" & DiskusVersion & "-"

package diskus:
  provisioning:
    tarball url = DiskusBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "6ed6fbbd8b14c9daf2e56e690ee16761ceea5bf73b48813b3d723d8498146dc4",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "diskus",
      packageId = "diskus@" & DiskusVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:diskus@" & DiskusVersion &
        ":linux-x86_64:sha256:6ed6fbbd8b14c9daf2e56e690ee16761ceea5bf73b48813b3d723d8498146dc4",
      version = DiskusVersion

    # Upstream ships no musl aarch64 build; this one needs glibc 2.17 or newer.
    tarball url = DiskusBase & "aarch64-unknown-linux-gnu.tar.gz",
      sha256 = "de8d7b4147911ed228fffeb49e4d19bc42c23a65eb4e3db98058ad9778a835cb",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "diskus",
      packageId = "diskus@" & DiskusVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:diskus@" & DiskusVersion &
        ":linux-aarch64:sha256:de8d7b4147911ed228fffeb49e4d19bc42c23a65eb4e3db98058ad9778a835cb",
      version = DiskusVersion

    tarball url = DiskusBase & "x86_64-apple-darwin.tar.gz",
      sha256 = "6f83be20575ad8227758681f0b0021d5fbbf1019867ba418a43177e18a0152cb",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "diskus",
      packageId = "diskus@" & DiskusVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:diskus@" & DiskusVersion &
        ":macos-x86_64:sha256:6f83be20575ad8227758681f0b0021d5fbbf1019867ba418a43177e18a0152cb",
      version = DiskusVersion

    tarball url = DiskusBase & "aarch64-apple-darwin.tar.gz",
      sha256 = "85d5b4f79c0986e1c25ce35b4df5376c9d4a40ce178b94f7a4962ed629999a7a",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "diskus",
      packageId = "diskus@" & DiskusVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:diskus@" & DiskusVersion &
        ":macos-aarch64:sha256:85d5b4f79c0986e1c25ce35b4df5376c9d4a40ce178b94f7a4962ed629999a7a",
      version = DiskusVersion

    tarball url = DiskusBase & "x86_64-pc-windows-gnu.zip",
      sha256 = "80f116817cb30c7f748424b605a2990471afb2fef06b0cce91468c6182f6d69c",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "diskus.exe",
      packageId = "diskus@" & DiskusVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:diskus@" & DiskusVersion &
        ":windows-x86_64:sha256:80f116817cb30c7f748424b605a2990471afb2fef06b0cce91468c6182f6d69c",
      version = DiskusVersion
