## `trdsql` from source: SQL over CSV, LTSV, JSON, YAML and TBLN files.
##
## trdsql runs SQL against text-format files and standard input (`SELECT *
## FROM -`) and writes the result in any of the same formats, or as tables
## and Markdown. It imports the files into an embedded SQLite database by
## default; it can also run the query in PostgreSQL or MySQL.
##
## ## What the version pins
##
## 1.2.3, upstream's newest release tag (`TrdsqlCommit`, 2026-05-29). The
## fetch pins GitHub's tag archive. Its SHA-256 was computed over that
## archive as reproduced from the upstream tag, because the authoring
## sandbox cannot download from codeload.github.com: `git archive
## --format=tar --prefix=trdsql-1.2.3/ v1.2.3 | gzip -cn` from a clone of the
## tag. The same command reproduces, byte for byte, the tag-archive digests
## this catalog already pins for shfmt 3.12.0 and addlicense 1.2.0, and the
## result equals the SHA-256 Homebrew records for this URL in its trdsql
## 1.2.3 formula. Upstream publishes no checksum for its source.
##
## ## How it is built
##
## As upstream's Makefile builds its releases: cgo on, so SQLite is
## mattn/go-sqlite3 with the SQLite amalgamation it bundles (a C compiler is
## the only C dependency), the `sqlite_math_functions` build tag, and
## `-X github.com/noborus/trdsql.Version=v1.2.3`, which is what
## `git describe --tags` stamps there and what `trdsql -version` prints.
## Nixpkgs (`pkgs/by-name/tr/trdsql`) builds the same way with the `-s -w`
## this recipe also passes. Without cgo, upstream's `database_connect.go`
## falls back to the pure-Go modernc.org/sqlite driver and loses the
## `sqlite3_ext` function library, so cgo stays on.
##
## `go_package(staticCgo = true)` makes zig the C compiler and linker for
## the host CPU's musl and links statically, as `packages/source/prysm`
## does, so the executable runs on any Linux host. Neither Nixpkgs nor
## Spack offers a build option for this package, so `config:` declares
## none.
##
## `go.mod` declares `go 1.25.0`, a minimum toolchain
## (https://go.dev/doc/toolchain). The module closure is pinned by the
## `go.sum` inside the archive, verified by `go mod download`; see
## `go_package` and `packages/source/shfmt`.
##
## ## Status
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/trdsql --tool-provisioning=path` with Go 1.26.10 and
## zig 0.13.0 on Linux x86_64. That sandbox cannot reach
## codeload.github.com, so the source archive was placed in the fetch
## cache beforehand and the fetch step checked its SHA-256. The
## executable is static, prints `trdsql version v1.2.3`, and
## `test_trdsql_source.nim` ran the shared GROUP BY against it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TrdsqlVersion* = "1.2.3"
  TrdsqlCommit* = "d02cd91adc553408935605f09217b5ade48f766d"
    ## The commit `refs/tags/v1.2.3` names.
  TrdsqlSourceUrl* =
    "https://github.com/noborus/trdsql/archive/refs/tags/v" &
      TrdsqlVersion & ".tar.gz"
  TrdsqlSourceSha256* =
    "23a80d1c7cf44f458440ad9b6ffc5dc9305e98f191fbce102f47bf6be2c4fb17"
  TrdsqlMainPackage* = "./cmd/trdsql"
  TrdsqlTags* = @["sqlite_math_functions"]
    ## Upstream's Makefile `TAGS`: SQLite's built-in math functions.
  TrdsqlLdflags* =
    "-s -w -X github.com/noborus/trdsql.Version=v" & TrdsqlVersion

package trdsqlSource:
  versions:
    "1.2.3":
      sourceRevision = "v" & TrdsqlVersion
      sourceUrl = TrdsqlSourceUrl
      sourceRepository = "https://github.com/noborus/trdsql.git"

  fetch:
    url: TrdsqlSourceUrl
    sha256: TrdsqlSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.25.0`: a minimum, not a preference.
    "go >=1.25"
    # The C compiler and linker of the static cgo build, for the SQLite
    # amalgamation mattn/go-sqlite3 bundles.
    "zig >=0.13 <0.14"

  config:
    discard

  executable trdsql:
    discard

  build:
    setCurrentOwningPackageOverride("trdsqlSource")
    try:
      let pkg = go_package(
        binaryName = "trdsql",
        mainPackage = TrdsqlMainPackage,
        ldflags = TrdsqlLdflags,
        tags = TrdsqlTags,
        staticCgo = true)
      discard pkg.executable("trdsql")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
