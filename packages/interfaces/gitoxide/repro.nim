## gitoxide -- gitoxide, a pure-Rust implementation of git: the `gix`
## plumbing command and the `ein` porcelain command
## (https://github.com/GitoxideLabs/gitoxide).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Both commands
## are part of it: one build of the `gitoxide` crate produces the two
## executables.
##
## ## Realizations
##
## `packages/source/gitoxide` builds it from the crates.io release.
##
## Linux x86_64: upstream's `max-pure` release archive for 0.62.0, attached
## to the GitHub release `v0.62.0`: the feature set the source recipe builds
## too. Upstream builds both a glibc and a static musl archive; the musl one
## is pinned, so the commands run whatever the host's libc. The SHA-256 below
## is the one upstream publishes for that archive in the release's
## `hashes.sha256`, and the archive downloaded on 2026-12-10 hashes to the
## same value. It holds `gix` and `ein`, with the licences, README and
## changelog, under one top directory, which `extractPath` strips. Upstream
## also publishes archives for other Linux CPUs, macOS and Windows, which are
## not pinned here.

import repro_project_dsl

const
  GitoxideVersion = "0.62.0"
  GitoxideMuslDir = "gitoxide-max-pure-v" & GitoxideVersion &
    "-x86_64-unknown-linux-musl"

package gitoxide:
  provisioning:
    tarball url = "https://github.com/GitoxideLabs/gitoxide/releases/download/v" &
        GitoxideVersion & "/" & GitoxideMuslDir & ".tar.gz",
      sha256 = "bdd6fa1cb52cee3485d5febd9410da5685e2efce30e7053beb106eda0c7e271e",
      archiveType = "tar.gz",
      extractPath = GitoxideMuslDir,
      executablePath = "gix",
      extraExecutable = "ein",
      packageId = "gitoxide@" & GitoxideVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:gitoxide@" & GitoxideVersion &
        ":linux-x86_64:sha256:bdd6fa1cb52cee3485d5febd9410da5685e2efce30e7053beb106eda0c7e271e",
      version = GitoxideVersion

  executable gix:
    discard

  executable ein:
    discard
