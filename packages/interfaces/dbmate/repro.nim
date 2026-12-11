## dbmate -- a framework-independent database migration tool
## (amacneil/dbmate): plain-SQL migrations for PostgreSQL, MySQL, SQLite,
## ClickHouse and others.
##
## The canonical identity of the package. `packages/source/dbmate` builds
## 2.35.1 from source, the newest release the catalog's Go toolchain builds;
## the arm below realizes upstream's own Linux x86_64 build of 2.39.0.
##
## ## Realizations
##
## Upstream's release asset for 2.39.0
## (https://github.com/amacneil/dbmate/releases/tag/v2.39.0):
## `dbmate-linux-amd64`, a bare static executable with no archive around it,
## so the arm is `archiveType = "raw"` and the realize step renames the
## download to `dbmate`.
##
## Upstream publishes no checksum file for the release. The SHA-256 below was
## computed over the file downloaded from the GitHub release (2026-12-10),
## which printed `dbmate version 2.39.0` for `--version`. Only Linux x86_64
## is pinned here.

import repro_project_dsl

const
  DbmateVersion = "2.39.0"
  DbmateBase = "https://github.com/amacneil/dbmate/releases/download/v" &
    DbmateVersion & "/dbmate-"

package dbmate:
  provisioning:
    tarball url = DbmateBase & "linux-amd64",
      sha256 = "a11ed8783821c7b43bb00b5e9a25ff01114826576077c496907830d691ed7b5c",
      archiveType = "raw",
      executablePath = "dbmate",
      packageId = "dbmate@" & DbmateVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dbmate@" & DbmateVersion &
        ":linux-x86_64:sha256:a11ed8783821c7b43bb00b5e9a25ff01114826576077c496907830d691ed7b5c",
      version = DbmateVersion
