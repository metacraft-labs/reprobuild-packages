## mergiraf -- mergiraf, a syntax-aware git merge driver built on
## tree-sitter grammars (https://codeberg.org/mergiraf/mergiraf).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Git runs the
## command as a merge driver once a configuration names it
## (`merge.mergiraf.driver`) and an attributes file routes paths to it
## (`* merge=mergiraf`); the `mergiraf solve` and `mergiraf review`
## subcommands are run by hand.
##
## ## Realizations
##
## `packages/source/mergiraf` builds it from the crates.io release.
##
## Linux x86_64: upstream's release archive for 0.20.0
## (https://codeberg.org/mergiraf/mergiraf/releases/tag/v0.20.0). Upstream
## builds both a glibc and a static musl binary; the musl one is pinned, so
## the command runs whatever the host's libc. The archive holds the single
## file `mergiraf` at its root, so nothing is stripped. Upstream publishes
## no checksum file: the SHA-256 below was computed over the archive
## downloaded from the release on 2026-12-10, and two independent downloads
## gave the same value. Upstream also publishes aarch64 Linux, macOS and
## Windows archives, which are not pinned here.

import repro_project_dsl

const
  MergirafVersion = "0.20.0"
  MergirafBase = "https://codeberg.org/mergiraf/mergiraf/releases/download/v" &
    MergirafVersion & "/mergiraf_"

package mergiraf:
  provisioning:
    tarball url = MergirafBase & "x86_64-unknown-linux-musl.tar.gz",
      sha256 = "fc77469be936b02ab9021b984a3aebc9250a21ae3d264f2ef2198eb8b31b2a7b",
      archiveType = "tar.gz",
      executablePath = "mergiraf",
      packageId = "mergiraf@" & MergirafVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:mergiraf@" & MergirafVersion &
        ":linux-x86_64:sha256:fc77469be936b02ab9021b984a3aebc9250a21ae3d264f2ef2198eb8b31b2a7b",
      version = MergirafVersion

  executable mergiraf:
    discard
