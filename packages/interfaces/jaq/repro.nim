## jaq -- a jq clone focused on correctness, speed and simplicity
## (01mf02/jaq): runs jq filters over JSON, and reads and writes other
## formats such as YAML and CBOR (`--from`, `--to`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/jaq` builds the same version from its crates.io
## crate.
##
## ## Realizations
##
## Upstream's release binary for 3.2.0
## (https://github.com/01mf02/jaq/releases/tag/v3.2.0), as its `release.yml`
## workflow names it: `jaq-x86_64-unknown-linux-musl`, the static musl build
## rather than the glibc one, so the binary runs whatever the host's libc.
## Upstream ships bare executables with no archive around them, so the arm is
## `archiveType = "raw"` and the realize step renames the download to the
## declared `executablePath`, which is what makes the program callable as
## `jaq` despite the target-suffixed upstream file name. Only Linux x86_64 is
## pinned here; upstream also publishes Linux aarch64, ARM, i686, macOS and
## Windows builds.
##
## The arm declares its `version`, because the engine offers an arm without
## one only to uses that name no version range.
##
## Upstream publishes no checksum file for the release. The SHA-256 below was
## computed over the file as downloaded from the GitHub release (2026-12-10).
## It is a static-pie x86-64 ELF; it was not run here.

import repro_project_dsl

const
  JaqReleaseVersion = "3.2.0"
  JaqReleaseBase = "https://github.com/01mf02/jaq/releases/download/v" &
    JaqReleaseVersion & "/jaq-"

package jaq:
  provisioning:
    tarball url = JaqReleaseBase & "x86_64-unknown-linux-musl",
      sha256 = "3ae029d4af2f7392aa48fa87670651efc960250c9421acda8933c3661945925f",
      archiveType = "raw",
      executablePath = "jaq",
      packageId = "jaq@" & JaqReleaseVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jaq@" & JaqReleaseVersion &
        ":linux-x86_64:sha256:3ae029d4af2f7392aa48fa87670651efc960250c9421acda8933c3661945925f",
      version = JaqReleaseVersion
