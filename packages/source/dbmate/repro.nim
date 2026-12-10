## `dbmate` from source: the database migration tool.
##
## ## What the version pins
##
## Upstream release 2.35.1, tag `v2.35.1`, commit
## `b735560813732661b34e1743cda76ec81ceb02bf` (a lightweight tag). The Go
## module is `github.com/amacneil/dbmate/v2` and its main package is the
## module root. The version is a constant in the source
## (`pkg/dbmate/version.go`), so no ldflags stamp it: `dbmate --version`
## prints `dbmate version 2.35.1`.
##
## This is older than the 2.39.0 `packages/interfaces/dbmate` realizes from
## upstream's binary, on purpose. Every dbmate release from 2.36.0 names
## `toolchain go1.27.x` in its `go.mod`, newer than the catalog's Go (1.26.10),
## and under Go's default `GOTOOLCHAIN=auto` the module download step would
## fetch that toolchain from the module proxy and build with a compiler this
## recipe does not declare (`go_package` cannot set `GOTOOLCHAIN=local`).
## 2.35.1 says `go 1.25.0` and `toolchain go1.26.6`, both satisfied by the
## catalog's Go, which therefore compiles it. Move to the newest release once
## the catalog carries a Go that satisfies its `toolchain` line.
##
## The source is GitHub's archive of the tag. Upstream publishes no source
## checksum, and github.com archive downloads were refused from the sandbox
## this recipe was written in (HTTP 403), so the SHA-256 below is over bytes
## reproduced there the way GitHub writes the archive:
## `git archive --format=tar --prefix=dbmate-2.35.1/ <commit> | gzip -n`
## (git 2.43.0, GNU gzip, 2026-12-10), the command that reproduced this
## catalog's pinned shfmt archive digest and Spack's duckdb 1.5.2 digest.
## The module closure is pinned by the `go.sum` inside it, as for every Go
## recipe here (see `go_package`).
##
## ## What is built
##
## Upstream's Linux release build (`Makefile`): cgo on, tags
## `sqlite_omit_load_extension`, `sqlite_fts5` and `sqlite_json`, ldflags
## `-s`. cgo is required: the SQLite driver (mattn/go-sqlite3 1.14.42) and
## `main_cgo.go` are `//go:build cgo`, so a build without it silently drops
## SQLite support. Like upstream's Linux release binary, the result is
## fully static: `go_package(staticCgo = true)` makes zig the C compiler and
## linker against musl and adds `netgo,osusergo`, as for prysm. (Its plain
## `cgo = true` gives the build step no C compiler: `gcc` is not among the
## tools it provisions.)
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/db/dbmate/package.nix` (2.38.2): `buildGoModule`,
## `tags = [ "fts5" ]` (go-sqlite3 accepts `fts5` and `sqlite_fts5` alike),
## and sqlite only as a check input. This recipe takes upstream's fuller tag
## set: `sqlite_omit_load_extension` matches the released binary, and
## `sqlite_json` is a no-op in go-sqlite3 1.14.42, kept for parity. Spack has
## no dbmate package. Neither exposes configuration options for it.
##
## Build status: see `DbmateBuildStatus`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DbmateVersion* = "2.35.1"
  DbmateCommit* = "b735560813732661b34e1743cda76ec81ceb02bf"
  DbmateArchiveUrl* =
    "https://github.com/amacneil/dbmate/archive/refs/tags/v2.35.1.tar.gz"
  DbmateArchiveSha256* =
    "2576832a3405c5011ad948cdf5a3c08e35158396bc1007cc95057047b68e81cd"
    ## 142 389 bytes; see the header for how it was taken.
  DbmateTreeId* = "ae4a4df1be5e3ed7c729d147171a0f5704720887"
    ## `git rev-parse <commit>^{tree}`, to check a digest mismatch against.
  DbmateGoModGo* = "1.25.0"
  DbmateGoModToolchain* = "1.26.6"
    ## The `go` and `toolchain` lines of this release's `go.mod`. Both must
    ## be at most the catalog Go's version, or the download step switches
    ## toolchains (see the header).
  DbmateBuildStatus* = "built in the cloud sandbox (V2)"
    ## 2026-12-10, repro 0.2.38 (reprobuild 053c9e1), path-mode tools with
    ## go 1.26.10 and zig 0.13 from their tarball arms: a static executable
    ## that printed `dbmate version 2.35.1` and applied a SQLite migration.
  DbmateTags* = @["sqlite_omit_load_extension", "sqlite_fts5", "sqlite_json"]
  DbmateLdflags* = "-s"

package dbmateSource:
  versions:
    "2.35.1":
      sourceRevision = "v" & DbmateVersion
      sourceUrl = DbmateArchiveUrl
      sourceRepository = "https://github.com/amacneil/dbmate.git"

  fetch:
    url: "https://github.com/amacneil/dbmate/archive/refs/tags/v2.35.1.tar.gz"
    sha256: "2576832a3405c5011ad948cdf5a3c08e35158396bc1007cc95057047b68e81cd"
    # A GitHub tag archive wraps its tree in one `dbmate-2.35.1/` directory,
    # so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.25.0` and `toolchain go1.26.6`.
    "go >=1.26.6"
    # The C compiler and linker of the static cgo build: mattn/go-sqlite3
    # compiles its bundled SQLite.
    "zig >=0.13 <0.14"

  config:
    discard

  executable dbmate:
    discard

  build:
    setCurrentOwningPackageOverride("dbmateSource")
    try:
      let pkg = go_package(
        binaryName = "dbmate",
        mainPackage = ".",
        ldflags = DbmateLdflags,
        tags = DbmateTags,
        staticCgo = true)
      discard pkg.executable("dbmate")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
