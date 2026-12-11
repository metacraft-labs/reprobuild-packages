## amp -- Amp, a modal terminal text editor inspired by Vim, written in Rust
## (github.com/jmacdonald/amp, https://amp.rs).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source recipe `packages/source/amp` builds the same release. Nixpkgs
## carries the same program as the attribute `amp`; Spack's `amp` is an
## unrelated project (a multi-physics framework).
##
## ## Realizations
##
## Upstream attaches a bare, statically linked (musl, static-pie) Linux
## x86_64 executable to the 0.7.1 GitHub release,
## `amp-x86_64-unknown-linux-musl`, with no archive around it, so the slice
## is `archiveType = "raw"` and the realize step renames the download to
## `amp`. Upstream publishes no checksum for it: the SHA-256 below was
## computed over the file downloaded from the release on 2026-12-10. The arm
## declares its `version`, so ranged uses (`"amp >=0.7"`) are offered it.

import repro_project_dsl

const
  AmpVersion = "0.7.1"
  AmpLinuxX64Sha256 =
    "b9d3a1fcbdc683ce680a7c7f4f36570ba6772329fe02232a517659fecab56db3"

package amp:
  provisioning:
    tarball url = "https://github.com/jmacdonald/amp/releases/download/" &
        AmpVersion & "/amp-x86_64-unknown-linux-musl",
      sha256 = AmpLinuxX64Sha256,
      archiveType = "raw",
      executablePath = "amp",
      packageId = "amp@" & AmpVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:amp@" & AmpVersion &
        ":linux-x86_64:sha256:" & AmpLinuxX64Sha256,
      version = AmpVersion
