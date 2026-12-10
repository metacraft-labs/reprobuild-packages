## nushell -- Nushell, a shell whose pipelines carry structured data.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its command is
## `nu`. The from-source recipe `packages/source/nushell` builds the same
## version from the `nu` crate.
##
## Version 0.117.0. Upstream attaches prebuilt archives to each GitHub
## release; the Linux slices below take the static `-unknown-linux-musl`
## builds rather than the glibc ones, so the binary runs whatever the host's
## libc. Each archive holds `nu` (and the bundled plugins) under one
## `nu-<version>-<target>/` directory, which `stripComponents = 1` removes.
## Each SHA-256 below is the one upstream publishes in the release's
## `SHA256SUMS`, and matches the archive downloaded on 2026-12-10.

import repro_project_dsl

const
  NushellVersion* = "0.117.0"
  NushellBase = "https://github.com/nushell/nushell/releases/download/" &
    NushellVersion & "/nu-" & NushellVersion & "-"

package nushell:
  provisioning:
    tarball url = NushellBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "2b808786d44af41170a29f8b9a15b5113bb6ea5dda9221098eca932f8a149924",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "nu",
      packageId = "nushell@" & NushellVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:nushell@" & NushellVersion &
        ":linux-x86_64:sha256:2b808786d44af41170a29f8b9a15b5113bb6ea5dda9221098eca932f8a149924"

    tarball url = NushellBase & "aarch64-unknown-linux-musl.tar.gz",
      sha256 = "19966b94ae19f52e2cf0402cb99844ddfa06e2361cf6c77b1b2e29abd17e9188",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "nu",
      packageId = "nushell@" & NushellVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:nushell@" & NushellVersion &
        ":linux-aarch64:sha256:19966b94ae19f52e2cf0402cb99844ddfa06e2361cf6c77b1b2e29abd17e9188"
