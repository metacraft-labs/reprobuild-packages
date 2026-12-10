## erdtree -- a file-tree view with each entry's disk usage, that honours
## `.gitignore` and colours by file type (solidiquis/erdtree). The command
## is `erd`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/erdtree` builds the same release from its
## crates.io crate; the nixpkgs attribute of the same name is `erdtree`.
##
## Release 3.1.2 panics when its output pipe closes early (`erd | head`);
## upstream fixed that after the release and has not released since.
##
## ## Realizations
##
## Upstream's release assets for 3.1.2
## (https://github.com/solidiquis/erdtree/releases/tag/v3.1.2), named
## `erd-v3.1.2-<target>`. Each `.tar.gz` holds `erd`, `CHANGELOG.md`,
## `README.md` and `LICENSE` at the archive root, so nothing is stripped.
##
## * Linux x86_64 and aarch64: the static `-unknown-linux-musl` builds
##   rather than the glibc ones, so the binary runs whatever the host's
##   libc.
## * macOS x86_64 and aarch64: the `-apple-darwin` builds, which need
##   macOS 12 or newer.
## * Windows x86_64: a bare `erd-v3.1.2-x86_64-pc-windows-msvc.exe` with no
##   archive around it, so that arm is `archiveType = "raw"` and the realize
##   step renames the download to `erd.exe`. Upstream builds no Windows
##   aarch64.
##
## Upstream publishes no checksums, so each SHA-256 below was computed over
## the asset downloaded from the GitHub release (2026-12-10).
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl

const
  ErdtreeVersion = "3.1.2"
  ErdtreeBase = "https://github.com/solidiquis/erdtree/releases/download/v" &
    ErdtreeVersion & "/erd-v" & ErdtreeVersion & "-"

package erdtree:
  provisioning:
    tarball url = ErdtreeBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "bfa4ebea71f59fdc175f67451c0b42b23a0cd2873ac44648857e14f0d3a78c98",
      archiveType = "tar.gz",
      executablePath = "erd",
      packageId = "erdtree@" & ErdtreeVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:erdtree@" & ErdtreeVersion &
        ":linux-x86_64:sha256:bfa4ebea71f59fdc175f67451c0b42b23a0cd2873ac44648857e14f0d3a78c98",
      version = ErdtreeVersion

    tarball url = ErdtreeBase & "aarch64-unknown-linux-musl.tar.gz",
      sha256 = "5ad6d70a7ba9636f80a724e669e7ffe9daf2370f8a3f6095e33779e166ced4c2",
      archiveType = "tar.gz",
      executablePath = "erd",
      packageId = "erdtree@" & ErdtreeVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:erdtree@" & ErdtreeVersion &
        ":linux-aarch64:sha256:5ad6d70a7ba9636f80a724e669e7ffe9daf2370f8a3f6095e33779e166ced4c2",
      version = ErdtreeVersion

    tarball url = ErdtreeBase & "x86_64-apple-darwin.tar.gz",
      sha256 = "ba817e64b09e2f2505c8ce71df941aa5d73046d5bebdff83b656541cdbead688",
      archiveType = "tar.gz",
      executablePath = "erd",
      packageId = "erdtree@" & ErdtreeVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:erdtree@" & ErdtreeVersion &
        ":macos-x86_64:sha256:ba817e64b09e2f2505c8ce71df941aa5d73046d5bebdff83b656541cdbead688",
      version = ErdtreeVersion

    tarball url = ErdtreeBase & "aarch64-apple-darwin.tar.gz",
      sha256 = "58cda585024b437550eafec1a5c7fbdbc917153e3b2f09571637f941a48d265f",
      archiveType = "tar.gz",
      executablePath = "erd",
      packageId = "erdtree@" & ErdtreeVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:erdtree@" & ErdtreeVersion &
        ":macos-aarch64:sha256:58cda585024b437550eafec1a5c7fbdbc917153e3b2f09571637f941a48d265f",
      version = ErdtreeVersion

    tarball url = ErdtreeBase & "x86_64-pc-windows-msvc.exe",
      sha256 = "df359e20e5a38384c27b98667d780c5bd5ab1ce4bac739a5fa9c5ed25511a0a1",
      archiveType = "raw",
      executablePath = "erd.exe",
      packageId = "erdtree@" & ErdtreeVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:erdtree@" & ErdtreeVersion &
        ":windows-x86_64:sha256:df359e20e5a38384c27b98667d780c5bd5ab1ce4bac739a5fa9c5ed25511a0a1",
      version = ErdtreeVersion
