## csview -- a CSV pretty printer (wfxr/csview): renders CSV and TSV files as
## tables, with CJK and emoji width support.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/csview` builds the same version from its crates.io
## crate.
##
## ## Realizations
##
## Upstream's release archive for 1.3.4
## (https://github.com/wfxr/csview/releases/tag/v1.3.4), as its `CICD.yml`
## workflow names it: `csview-v1.3.4-x86_64-unknown-linux-musl.tar.gz`, the
## static musl build rather than the glibc one, so the binary runs whatever
## the host's libc. It holds `csview` beside the README, both licenses and
## shell completions under `csview-v1.3.4-x86_64-unknown-linux-musl/`, which
## `stripComponents = 1` removes. Only Linux x86_64 is pinned here; upstream
## also publishes Linux aarch64, macOS and Windows builds.
##
## The arm declares its `version`, because the engine offers an arm without
## one only to uses that name no version range.
##
## Upstream publishes no checksum file for the release. The SHA-256 below was
## computed over the archive as downloaded from the GitHub release
## (2026-12-10). The archive's listing was checked (the binary is a
## static-pie x86-64 ELF); the binary was not run here.

import repro_project_dsl

const
  CsviewReleaseVersion = "1.3.4"
  CsviewReleaseBase = "https://github.com/wfxr/csview/releases/download/v" &
    CsviewReleaseVersion & "/csview-v" & CsviewReleaseVersion & "-"

package csview:
  provisioning:
    tarball url = CsviewReleaseBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "f5e0cd5b54f1002b570d0b2ad832ac8cd95b6ec822560ad0914812660a5f76a9",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "csview",
      packageId = "csview@" & CsviewReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:csview@" & CsviewReleaseVersion &
        ":linux-x86_64:sha256:f5e0cd5b54f1002b570d0b2ad832ac8cd95b6ec822560ad0914812660a5f76a9",
      version = CsviewReleaseVersion
