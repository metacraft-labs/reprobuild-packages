## sccache -- the shared compilation cache: a ccache-like wrapper for C,
## C++ and Rust compilers that can keep its cache on local disk or in remote
## storage.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## build is `packages/source/sccache`.
##
## The archive is upstream's own Linux x86_64 build of 0.21.0, the version
## the source recipe builds:
## `sccache-v0.21.0-x86_64-unknown-linux-musl.tar.gz`, a statically linked
## executable under `sccache-v0.21.0-x86_64-unknown-linux-musl/`, which
## `stripComponents = 1` removes. Upstream's build has every storage backend
## compiled in; the source build has only the local disk cache. The SHA-256
## below was computed over the downloaded archive and matches the `.sha256`
## file upstream publishes beside it. Upstream's builds for other systems
## are not declared here yet.

import repro_project_dsl

const
  SccacheVersion = "0.21.0"
  SccacheLinuxX86_64Sha256 =
    "178e37c0b0d48f8f95f72b6ea9e1f2c1327be93822dc98de36d25c851dc65c80"

package sccache:
  provisioning:
    tarball url = "https://github.com/mozilla/sccache/releases/download/v" &
        SccacheVersion & "/sccache-v" & SccacheVersion &
        "-x86_64-unknown-linux-musl.tar.gz",
      sha256 = SccacheLinuxX86_64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "sccache",
      packageId = "sccache@" & SccacheVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:sccache@" & SccacheVersion &
        ":linux-x86_64:sha256:" & SccacheLinuxX86_64Sha256
