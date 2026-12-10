## duckdb -- the DuckDB command-line shell: the in-process analytical SQL
## engine that queries CSV, Parquet and JSON files directly.
##
## The canonical identity of the package. `packages/source/duckdb` builds the
## same release from source; the arm below realizes upstream's own Linux
## x86_64 build of it.
##
## ## Realizations
##
## Upstream's release archive for 2.0.1
## (https://github.com/duckdb/duckdb/releases/tag/v2.0.1):
## `duckdb-cli-linux-amd64.tar.gz`, which holds the single executable
## `duckdb` at its root, so there is nothing to strip. It is a glibc
## executable that links libstdc++. From 2.0 the archive is a `.tar.gz`;
## earlier releases published `duckdb_cli-linux-amd64.zip`.
##
## Upstream publishes no checksum file for the release. The SHA-256 below was
## computed over the archive downloaded from the GitHub release (2026-12-10),
## and the `duckdb` it holds printed `v2.0.1 (Cyanoptera) 8d78114e90` for
## `--version`. Only Linux x86_64 is pinned here.
##
## Upstream's build installs extensions from extensions.duckdb.org on first
## use (autoinstall and autoload default to on); the source recipe's build
## does not, see its header.

import repro_project_dsl

const
  DuckdbVersion = "2.0.1"
  DuckdbBase = "https://github.com/duckdb/duckdb/releases/download/v" &
    DuckdbVersion & "/duckdb-cli-"

package duckdb:
  provisioning:
    tarball url = DuckdbBase & "linux-amd64.tar.gz",
      sha256 = "b676268be4d39e4e41a904442c9796c9914e645cc085c7505f048f2c992b5eca",
      archiveType = "tar.gz",
      executablePath = "duckdb",
      packageId = "duckdb@" & DuckdbVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:duckdb@" & DuckdbVersion &
        ":linux-x86_64:sha256:b676268be4d39e4e41a904442c9796c9914e645cc085c7505f048f2c992b5eca",
      version = DuckdbVersion
