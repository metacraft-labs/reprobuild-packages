## elvish -- Elvish, an expressive programming language and interactive shell
## with structured values in its pipelines.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source recipe `packages/source/elvish` builds the same version.
##
## Version 0.21.0. Upstream publishes its official static builds on
## `dl.elv.sh`, one `elvish-v<version>.tar.gz` per platform holding the
## single `elvish` executable at the archive root, each with a
## `.sha256sum` file beside it. Each SHA-256 below is the one in that
## file, and matches the archive downloaded on 2026-12-10.

import repro_project_dsl

const
  ElvishVersion* = "0.21.0"
  ElvishBase = "https://dl.elv.sh/"
  ElvishArchive = "/elvish-v" & ElvishVersion & ".tar.gz"

package elvish:
  provisioning:
    tarball url = ElvishBase & "linux-amd64" & ElvishArchive,
      sha256 = "d78f961addda5d1d3bdd0c1a70ad23ca77a308c27008fb8b9ec83777b58f7572",
      archiveType = "tar.gz",
      executablePath = "elvish",
      packageId = "elvish@" & ElvishVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:elvish@" & ElvishVersion &
        ":linux-x86_64:sha256:d78f961addda5d1d3bdd0c1a70ad23ca77a308c27008fb8b9ec83777b58f7572"

    tarball url = ElvishBase & "linux-arm64" & ElvishArchive,
      sha256 = "5368c9dbdbcfe5565344ba73f0dbf87952b25a60d8e96de4347640c3a70437ee",
      archiveType = "tar.gz",
      executablePath = "elvish",
      packageId = "elvish@" & ElvishVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:elvish@" & ElvishVersion &
        ":linux-aarch64:sha256:5368c9dbdbcfe5565344ba73f0dbf87952b25a60d8e96de4347640c3a70437ee"
