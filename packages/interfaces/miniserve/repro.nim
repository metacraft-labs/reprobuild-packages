## miniserve -- serve a directory or single files over HTTP from the
## command line (svenstaro/miniserve).
##
## ## Realizations
##
## Upstream's release binaries for 0.35.0
## (https://github.com/svenstaro/miniserve/releases/tag/v0.35.0), bare
## executables named `miniserve-0.35.0-<rust target>` with no archive around
## them, so every arm is `archiveType = "raw"` and realize renames the
## download to `miniserve` (`miniserve.exe`). The Linux arms are the static
## `-unknown-linux-musl` builds. Upstream compresses its Linux and Windows
## binaries with UPX; the macOS ones are not compressed. Upstream builds no
## Windows arm64 binary.
##
## Version 0.35.0, the version the from-source recipe
## `packages/source/miniserve` builds.
##
## Upstream publishes no checksums. Each SHA-256 below was computed over the
## asset downloaded from the GitHub release (2026-12-10). Every arm declares
## its `version`, so a ranged `uses:` line is offered it.

import repro_project_dsl

const
  MiniserveVersion = "0.35.0"
  MiniserveBase = "https://github.com/svenstaro/miniserve/releases/download/v" &
    MiniserveVersion & "/miniserve-" & MiniserveVersion & "-"

package miniserve:
  provisioning:
    tarball url = MiniserveBase & "x86_64-pc-windows-msvc.exe",
      sha256 = "3229e75b40b3870382d23c9a0ecec880b9bd5f6e49160ce602bb15d00f275b6a",
      archiveType = "raw",
      executablePath = "miniserve.exe",
      version = MiniserveVersion,
      packageId = "miniserve@" & MiniserveVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:miniserve@" & MiniserveVersion &
        ":windows-x86_64:sha256:3229e75b40b3870382d23c9a0ecec880b9bd5f6e49160ce602bb15d00f275b6a"

    tarball url = MiniserveBase & "x86_64-unknown-linux-musl",
      sha256 = "c630ee030d5d9d83c88c5cc72f43ae215b0c214d64fd7afc92244fe369af2964",
      archiveType = "raw",
      executablePath = "miniserve",
      version = MiniserveVersion,
      packageId = "miniserve@" & MiniserveVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:miniserve@" & MiniserveVersion &
        ":linux-x86_64:sha256:c630ee030d5d9d83c88c5cc72f43ae215b0c214d64fd7afc92244fe369af2964"

    tarball url = MiniserveBase & "aarch64-unknown-linux-musl",
      sha256 = "732b1d5b30a3903580cee9ca24b2ff04ba2a5c78fa1ba6579dc5154fc431b40a",
      archiveType = "raw",
      executablePath = "miniserve",
      version = MiniserveVersion,
      packageId = "miniserve@" & MiniserveVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:miniserve@" & MiniserveVersion &
        ":linux-aarch64:sha256:732b1d5b30a3903580cee9ca24b2ff04ba2a5c78fa1ba6579dc5154fc431b40a"

    tarball url = MiniserveBase & "x86_64-apple-darwin",
      sha256 = "63a99448bf7c450f1264a1af313646df30251bdbc3284b8f4d2d55cee2b98c55",
      archiveType = "raw",
      executablePath = "miniserve",
      version = MiniserveVersion,
      packageId = "miniserve@" & MiniserveVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:miniserve@" & MiniserveVersion &
        ":macos-x86_64:sha256:63a99448bf7c450f1264a1af313646df30251bdbc3284b8f4d2d55cee2b98c55"

    tarball url = MiniserveBase & "aarch64-apple-darwin",
      sha256 = "8e8dc916b1dc3bc2a46bf5a44308caf7db153e6940db178668929e1de40d1fbb",
      archiveType = "raw",
      executablePath = "miniserve",
      version = MiniserveVersion,
      packageId = "miniserve@" & MiniserveVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:miniserve@" & MiniserveVersion &
        ":macos-aarch64:sha256:8e8dc916b1dc3bc2a46bf5a44308caf7db153e6940db178668929e1de40d1fbb"
