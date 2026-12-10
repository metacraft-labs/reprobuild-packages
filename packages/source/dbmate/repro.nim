## `dbmate` from source: the database migration tool.
##
## ## What the version pins
##
## Upstream release 2.39.0, tag `v2.39.0`, commit
## `200a14b0c5cc75414214716e06d77e89f8c205b8` (a lightweight tag), the
## release `packages/interfaces/dbmate` realizes from upstream's binary. The
## Go module is `github.com/amacneil/dbmate/v2` and its main package is the
## module root. The version is a constant in the source
## (`pkg/dbmate/version.go`), so no ldflags stamp it: `dbmate --version`
## prints `dbmate version 2.39.0`.
##
## The source is a `git archive` of that commit rather than GitHub's tag
## archive. Upstream publishes no source checksum, and the digest below is
## over bytes taken here: `git archive --format=tar HEAD` of a depth-1 fetch
## of the commit (git 2.43.0, 2026-12-10), the command the fetch edge runs.
## The module closure is pinned by the `go.sum` inside it; sum.golang.org
## records the module as `h1:ZADLq6Chg4Bq54P5CJujBmihXY69fcyvcQ5Yt7s7AXc=`.
##
## ## The Go toolchain
##
## `go.mod` says `go 1.26.0` and `toolchain go1.27.4`. The `go` line is the
## minimum, declared below; the `toolchain` line is only upstream's
## preference. Under `GOTOOLCHAIN=local` the catalog's Go builds the module
## as is; under `GOTOOLCHAIN=auto` (the default in go.dev's own `go.env`)
## the module download step would fetch go1.27.4 from the module proxy and
## build with that instead. `go_package` does not set the variable today.
##
## ## What is built
##
## Upstream's Linux release build (`Makefile`): cgo on, tags
## `sqlite_omit_load_extension`, `sqlite_fts5` and `sqlite_json`, ldflags
## `-s`. cgo is required: the SQLite driver (mattn/go-sqlite3) and
## `main_cgo.go` are `//go:build cgo`, so a build without it silently drops
## SQLite support. Upstream also links its portable release binary
## statically with `netgo,osusergo`; this recipe links glibc dynamically, as
## the catalog's other cgo builds against the host compiler do.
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
  DbmateVersion* = "2.39.0"
  DbmateCommit* = "200a14b0c5cc75414214716e06d77e89f8c205b8"
  DbmateGitUrl* = "https://github.com/amacneil/dbmate"
  DbmateArchiveSha256* =
    "0828a21738916e8c19a77ae766f629b642335cb555c1f470d2a09bba1ccd9da5"
    ## `git archive --format=tar <commit> | sha256sum`, 768 000 bytes.
  DbmateTreeId* = "07e7a8c2465ac48d328517b1080eb079283d31c7"
    ## `git rev-parse <commit>^{tree}`, whatever git wrote the archive.
  DbmateBuildStatus* = "not built"
  DbmateTags* = @["sqlite_omit_load_extension", "sqlite_fts5", "sqlite_json"]
  DbmateLdflags* = "-s"

package dbmateSource:
  versions:
    "2.39.0":
      sourceRevision = DbmateCommit
      sourceUrl = DbmateGitUrl
      sourceRepository = DbmateGitUrl

  fetch:
    gitUrl: DbmateGitUrl
    gitRevision: DbmateCommit
    sha256: DbmateArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum (see the header on its
    # `toolchain` line).
    "go >=1.26"
    # cgo: mattn/go-sqlite3 compiles its bundled SQLite.
    "gcc >=11"
    # The source is a `git archive` of the release commit.
    "git"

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
        cgo = true)
      discard pkg.executable("dbmate")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
