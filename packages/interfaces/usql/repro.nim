## usql -- a universal command-line client for SQL databases (xo/usql):
## one `psql`-like shell for PostgreSQL, MySQL, SQLite, SQL Server, Oracle,
## ClickHouse and many more.
##
## The canonical identity of the package. `packages/source/usql` builds the
## same release from source; the arm below realizes upstream's own Linux
## x86_64 build of it.
##
## ## Realizations
##
## Upstream's release archive for 0.21.6
## (https://github.com/xo/usql/releases/tag/v0.21.6):
## `usql-0.21.6-linux-amd64.tar.bz2`, which holds `usql` and `LICENSE` at its
## root. It is a dynamically linked glibc executable (libstdc++, libm,
## libgcc_s), built with upstream's `most` driver set, DuckDB included.
## Upstream also publishes a static build, `usql_static-...`, whose executable
## is named `usql_static`; the dynamic one is pinned so the command is `usql`.
##
## Upstream publishes no checksum file for the release. The SHA-256 below was
## computed over the archive downloaded from the GitHub release (2026-12-10),
## and the `usql` it holds printed `usql 0.21.6` for `--version`. Only Linux
## x86_64 is pinned here.

import repro_project_dsl

const
  UsqlVersion = "0.21.6"
  UsqlBase = "https://github.com/xo/usql/releases/download/v" &
    UsqlVersion & "/usql-" & UsqlVersion & "-"

package usql:
  provisioning:
    tarball url = UsqlBase & "linux-amd64.tar.bz2",
      sha256 = "b3046140f8f2add0e2afaaa595b824d445e933d400a00d50a1c038760d4ce13c",
      archiveType = "tar.bz2",
      executablePath = "usql",
      packageId = "usql@" & UsqlVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:usql@" & UsqlVersion &
        ":linux-x86_64:sha256:b3046140f8f2add0e2afaaa595b824d445e933d400a00d50a1c038760d4ce13c",
      version = UsqlVersion
