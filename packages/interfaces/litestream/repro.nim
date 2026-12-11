## litestream -- continuous streaming replication of SQLite databases to
## object storage or another file system (benbjohnson/litestream).
##
## The canonical identity of the package. `packages/source/litestream`
## builds 0.5.18 from source, the newest release the catalog's Go toolchain
## builds; the arm below realizes upstream's own Linux x86_64 build of
## 0.5.20.
##
## ## Realizations
##
## Upstream's release archive for 0.5.20
## (https://github.com/benbjohnson/litestream/releases/tag/v0.5.20):
## `litestream-0.5.20-linux-x86_64.tar.gz`, which holds `litestream`, its
## licence, README and example `etc/` files at its root, so there is nothing
## to strip. The executable is static (pure Go, `CGO_ENABLED=0`).
##
## The SHA-256 below matches upstream's published `checksums.txt` for the
## release and was recomputed over the archive downloaded from the GitHub
## release (2026-12-10); the `litestream` it holds printed `0.5.20` for
## `litestream version`. Only Linux x86_64 is pinned here.

import repro_project_dsl

const
  LitestreamVersion = "0.5.20"
  LitestreamBase = "https://github.com/benbjohnson/litestream/releases/download/v" &
    LitestreamVersion & "/litestream-" & LitestreamVersion & "-"

package litestream:
  provisioning:
    tarball url = LitestreamBase & "linux-x86_64.tar.gz",
      sha256 = "4e1688865b0b3e064de9ca3c6b4145389c4835b05c416e584f034b9c3bf424f6",
      archiveType = "tar.gz",
      executablePath = "litestream",
      packageId = "litestream@" & LitestreamVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:litestream@" & LitestreamVersion &
        ":linux-x86_64:sha256:4e1688865b0b3e064de9ca3c6b4145389c4835b05c416e584f034b9c3bf424f6",
      version = LitestreamVersion
