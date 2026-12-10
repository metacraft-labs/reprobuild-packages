## git-absorb -- `git commit --fixup`, but automatic.
##
## The canonical identity of the package, with upstream's Linux x86_64
## release archive as a realization. `packages/source/git-absorb` builds the
## same version from source.
##
## The archive is upstream's own static `x86_64-unknown-linux-musl` build of
## 0.9.0. It holds one `git-absorb-0.9.0-x86_64-unknown-linux-musl/`
## directory with the executable, the manual page and the licence, so one
## component is stripped. Upstream publishes no checksum file; the SHA-256
## was computed over the asset downloaded on 2026-12-10, whose executable
## reports `git-absorb 0.9.0`.

import repro_project_dsl

const
  GitAbsorbVersion = "0.9.0"
  GitAbsorbBase = "https://github.com/tummychow/git-absorb/releases/download/" &
    GitAbsorbVersion & "/git-absorb-" & GitAbsorbVersion & "-"

package `git-absorb`:
  provisioning:
    tarball url = GitAbsorbBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "517b442260a38617b05df0078b9e659b95068fabe8d0a83a33589d15f198d9a7",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "git-absorb",
      packageId = "git-absorb@" & GitAbsorbVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:git-absorb@" & GitAbsorbVersion &
        ":linux-x86_64:sha256:517b442260a38617b05df0078b9e659b95068fabe8d0a83a33589d15f198d9a7"
