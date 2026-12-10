## rbw -- rbw, the unofficial Bitwarden command-line client (`rbw`) and the
## agent that keeps its vault unlocked between commands (`rbw-agent`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## The realization below is upstream's own Linux x86_64 build of 1.15.0, the
## latest release of https://github.com/doy/rbw (tag `1.15.0`, commit
## `e673049e1fe58a1d266ce64722ea467e2edb9c2a`), attached to the GitHub
## release: `rbw_1.15.0_linux_amd64.tar.gz`, statically linked against musl,
## holding `rbw`, `rbw-agent` and `completion/{bash,fish,zsh}` at its root,
## so nothing is stripped. Upstream publishes no checksum for it, so the
## SHA-256 is of the archive downloaded on 2026-12-10 (7 121 819 bytes). The
## binaries were not run in the cloud sandbox. `rbw` starts `rbw-agent` from
## `PATH` (or `$RBW_AGENT`) and refuses an agent of another version, so it
## needs the `rbw-agent` that sits beside it in this archive. No other
## platform is published.
##
## The source recipe `packages/source/rbw` (`rbwSource`) builds the same
## release from its crates.io archive.

import repro_project_dsl

const
  RbwVersion = "1.15.0"

package rbw:
  provisioning:
    tarball url = "https://github.com/doy/rbw/releases/download/" &
        RbwVersion & "/rbw_" & RbwVersion & "_linux_amd64.tar.gz",
      sha256 = "d8174b0aeaccbcd80322ca41fb48bf2dbad8fc4d5d9c509c42bbb46d5e195395",
      archiveType = "tar.gz",
      executablePath = "rbw",
      packageId = "rbw@" & RbwVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:rbw@" & RbwVersion &
        ":linux-x86_64:sha256:d8174b0aeaccbcd80322ca41fb48bf2dbad8fc4d5d9c509c42bbb46d5e195395",
      version = RbwVersion
