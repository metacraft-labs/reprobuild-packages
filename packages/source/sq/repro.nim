## `sq` from source: query files and databases with one SQL-like language.
##
## sq reads CSV, TSV, JSON, Excel and other files and talks to SQLite,
## PostgreSQL, MySQL, SQL Server, Oracle and ClickHouse. It keeps named
## sources (`sq add`, `sq src`, `sq ls`), runs its own jq-style query
## language or native SQL (`sq sql`) against them, joins across sources,
## and writes the result as a table, CSV, JSON, Excel, Markdown and more.
##
## ## What the version pins, and why it is not the newest release
##
## 0.51.0 (`SqCommit`, 2026-05-11), the newest release this catalog can
## build from source. Upstream's newest release is 0.56.1, and two things
## keep it out of reach:
##
## * from 0.56.0 `go.mod` declares `go 1.27.4`, a minimum toolchain
##   (https://go.dev/doc/toolchain), and the catalog's `go` identity offers
##   no Go 1.27 yet;
## * from 0.52.0 sq links DuckDB through duckdb-go, whose bindings modules
##   carry DuckDB as prebuilt static libraries, and from 0.54.0 it also
##   embeds go-graphviz's prebuilt WebAssembly build of Graphviz. Neither is
##   built from source, and no build tag leaves them out.
##
## 0.51.0 has neither: its only C code is the SQLite amalgamation that
## mattn/go-sqlite3 v1.14.44 bundles (SQLite 3.53.0), and its Oracle driver
## is pure Go. The interface's release-archive arm provides 0.56.1.
##
## The fetch pins GitHub's tag archive. Its SHA-256 was computed over that
## archive as reproduced from the upstream tag, because the authoring
## sandbox cannot download from codeload.github.com: `git archive
## --format=tar --prefix=sq-0.51.0/ v0.51.0 | gzip -cn` from a clone of the
## tag. The same command reproduces, byte for byte, the tag-archive digests
## this catalog already pins for shfmt 3.12.0 and addlicense 1.2.0, and the
## SHA-256 Homebrew records for this repository's v0.56.1 archive. Upstream
## publishes no checksum for its source.
##
## ## How it is built
##
## As upstream's `.goreleaser-linux-amd64.yml` builds its Linux release:
## cgo on and linked statically, its seven build tags (`netgo` and the
## mattn/go-sqlite3 features `sqlite_vtable`, `sqlite_stat4`, `sqlite_fts5`,
## `sqlite_introspect`, `sqlite_json`, `sqlite_math_functions`), and
## `-s -w` with the version, commit and timestamp stamped into
## `cli/buildinfo`. The version keeps its `v`: sq refuses to start with a
## version that is not a `v`-prefixed semver. The timestamp is the commit's
## own date rather than the build's, so that two builds give the same
## bytes; Nixpkgs (`pkgs/by-name/sq/sq`) stamps a fixed date for the same
## reason. Upstream's Makefile also adds `sqlite_icu`, which needs ICU; its
## release builds leave it out, and so does this recipe.
##
## `go_package(staticCgo = true)` makes zig the C compiler and linker for
## the host CPU's musl, as `packages/source/prysm` does; upstream links its
## release statically against glibc instead. Neither Nixpkgs nor Spack
## offers a build option for this package, so `config:` declares none.
##
## The module closure is pinned by the `go.sum` inside the archive,
## verified by `go mod download`; see `go_package` and
## `packages/source/shfmt`.
##
## ## Status
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/sq --tool-provisioning=path` with Go 1.26.10 and
## zig 0.13.0 on Linux x86_64. That sandbox cannot reach
## codeload.github.com, so the source archive was placed in the fetch
## cache beforehand and the fetch step checked its SHA-256. The
## executable is static, prints `sq v0.51.0`, and
## `test_sq_source.nim` ran the shared GROUP BY against it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SqVersion* = "0.51.0"
  SqCommit* = "554f9fa87c46e0f906cb47719f6c135418a68504"
    ## The commit `refs/tags/v0.51.0` names.
  SqShortCommit* = "554f9fa8"
    ## The abbreviation upstream's release build stamps (`{{.ShortCommit}}`).
  SqCommitDate* = "2026-05-11T06:30:38Z"
  SqSourceUrl* =
    "https://github.com/neilotoole/sq/archive/refs/tags/v" & SqVersion &
      ".tar.gz"
  SqSourceSha256* =
    "fc0350854f40ef54a820744f622aac25a005c918f42e1e6181e13aff620c847a"
  SqMainPackage* = "."
    ## `main.go` sits at the module root.
  SqTags* = @["netgo", "sqlite_vtable", "sqlite_stat4", "sqlite_fts5",
    "sqlite_introspect", "sqlite_json", "sqlite_math_functions"]
    ## Upstream's Linux release tags, in its order.
  SqBuildinfo = "github.com/neilotoole/sq/cli/buildinfo"
  SqLdflags* =
    "-s -w" &
    " -X " & SqBuildinfo & ".Version=v" & SqVersion &
    " -X " & SqBuildinfo & ".Commit=" & SqShortCommit &
    " -X " & SqBuildinfo & ".Timestamp=" & SqCommitDate

package sqSource:
  versions:
    "0.51.0":
      sourceRevision = "v" & SqVersion
      sourceUrl = SqSourceUrl
      sourceRepository = "https://github.com/neilotoole/sq.git"

  fetch:
    url: SqSourceUrl
    sha256: SqSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.1`: a minimum, not a preference.
    "go >=1.26.1"
    # The C compiler and linker of the static cgo build, for the SQLite
    # amalgamation mattn/go-sqlite3 bundles.
    "zig >=0.13 <0.14"

  config:
    discard

  executable sq:
    discard

  build:
    setCurrentOwningPackageOverride("sqSource")
    try:
      let pkg = go_package(
        binaryName = "sq",
        mainPackage = SqMainPackage,
        ldflags = SqLdflags,
        tags = SqTags,
        staticCgo = true)
      discard pkg.executable("sq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
