## kondo -- finds software projects under a directory and deletes their
## build artefacts and dependency caches (`target/`, `node_modules/`,
## `.gradle/`, `__pycache__/`, ...) to reclaim disk space
## (tbillington/kondo).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe under `packages/source/kondo` builds the same release from its
## crates.io crate; the nixpkgs attribute of the same name is `kondo`. This
## is the command-line tool only; upstream's GUI (`kondo-ui`) is not
## released as a binary and is not part of this package.
##
## Release 0.9.0 counts Python `.venv` directories as cleanable artefacts,
## so cleaning a Python project deletes its virtual environment too.
##
## ## Realizations
##
## Upstream's release archives for 0.9.0, tagged `v0.9`
## (https://github.com/tbillington/kondo/releases/tag/v0.9), one per
## Rust target: `kondo-<target>.tar.gz`, and a `.zip` for Windows. Each
## holds the executable alone at the archive root (`kondo`, `kondo.exe` on
## Windows), so nothing is stripped.
##
## * Linux x86_64: the static `-unknown-linux-musl` build rather than the
##   glibc one, so the binary runs whatever the host's libc.
## * Linux aarch64: upstream builds `-unknown-linux-gnu` only, dynamically
##   linked against glibc 2.18 or newer.
## * macOS x86_64 and aarch64: the `-apple-darwin` builds.
## * Windows x86_64: the `-pc-windows-msvc` build, which needs the Visual
##   C++ runtime (`VCRUNTIME140.dll`). Upstream builds no Windows aarch64.
##
## Upstream publishes no checksums, so each SHA-256 below was computed over
## the archive downloaded from the GitHub release (2026-12-10).
##
## Every arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl

const
  KondoVersion = "0.9.0"
  KondoBase = "https://github.com/tbillington/kondo/releases/download/v0.9/" &
    "kondo-"

package kondo:
  provisioning:
    tarball url = KondoBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "b8855f3ba710661d9d2fb37a32919531697e020b2c0973dc46b1ac52a38048bc",
      archiveType = "tar.gz",
      executablePath = "kondo",
      packageId = "kondo@" & KondoVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:kondo@" & KondoVersion &
        ":linux-x86_64:sha256:b8855f3ba710661d9d2fb37a32919531697e020b2c0973dc46b1ac52a38048bc",
      version = KondoVersion

    # Upstream ships no musl aarch64 build; this one needs glibc 2.18 or newer.
    tarball url = KondoBase & "aarch64-unknown-linux-gnu.tar.gz",
      sha256 = "531cfc381e851300878e20f77ebd58724ddc28ecf5e48bec654f630f0bfc7fb0",
      archiveType = "tar.gz",
      executablePath = "kondo",
      packageId = "kondo@" & KondoVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:kondo@" & KondoVersion &
        ":linux-aarch64:sha256:531cfc381e851300878e20f77ebd58724ddc28ecf5e48bec654f630f0bfc7fb0",
      version = KondoVersion

    tarball url = KondoBase & "x86_64-apple-darwin.tar.gz",
      sha256 = "aa1500e275cefe8d8a7c84ef17367c00fcff5de2b2e595d4be91db940d69ff1d",
      archiveType = "tar.gz",
      executablePath = "kondo",
      packageId = "kondo@" & KondoVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:kondo@" & KondoVersion &
        ":macos-x86_64:sha256:aa1500e275cefe8d8a7c84ef17367c00fcff5de2b2e595d4be91db940d69ff1d",
      version = KondoVersion

    tarball url = KondoBase & "aarch64-apple-darwin.tar.gz",
      sha256 = "847d2f5d8fb242d8fc1eb64b08fba4b8ed9567bef7fb7ff23a7b8c7fd11fc3bc",
      archiveType = "tar.gz",
      executablePath = "kondo",
      packageId = "kondo@" & KondoVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:kondo@" & KondoVersion &
        ":macos-aarch64:sha256:847d2f5d8fb242d8fc1eb64b08fba4b8ed9567bef7fb7ff23a7b8c7fd11fc3bc",
      version = KondoVersion

    tarball url = KondoBase & "x86_64-pc-windows-msvc.zip",
      sha256 = "4c70e7de85bfaf1b66de931654e9943681af42b093cd591530fc0dd4cc4a0f88",
      archiveType = "zip",
      executablePath = "kondo.exe",
      packageId = "kondo@" & KondoVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:kondo@" & KondoVersion &
        ":windows-x86_64:sha256:4c70e7de85bfaf1b66de931654e9943681af42b093cd591530fc0dd4cc4a0f88",
      version = KondoVersion
