## sd -- an intuitive find-and-replace command, a `sed` alternative
## (chmln/sd).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 1.1.0, upstream's newest release.
##
## Linux x86_64 is upstream's static `x86_64-unknown-linux-musl` build,
## `sd-v1.1.0-x86_64-unknown-linux-musl.tar.gz`, which holds `sd` under a
## `sd-v1.1.0-x86_64-unknown-linux-musl/` directory beside the man page and
## completions; `stripComponents = 1` removes the directory. Upstream also
## publishes a glibc build; the static one runs whatever the host's libc.
##
## The tag's manifest still says 1.0.0, so the 1.1.0 command reports
## `sd 1.0.0`; that is upstream's own string, not a wrong pin.
##
## The source recipe `packages/source/sd` builds the same release.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10.
## Upstream publishes no checksum file of its own for it.

import repro_project_dsl

const
  SdVersion = "1.1.0"
  SdBase = "https://github.com/chmln/sd/releases/download/v" &
    SdVersion & "/sd-v" & SdVersion & "-"

package sd:
  provisioning:
    tarball url = SdBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "02f00f4777d43e8e95b7b8d49e1a0d6e502fed4b8e79c1c8b8063857a30caa2e",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "sd",
      packageId = "sd@" & SdVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:sd@" & SdVersion &
        ":linux-x86_64:sha256:02f00f4777d43e8e95b7b8d49e1a0d6e502fed4b8e79c1c8b8063857a30caa2e"
