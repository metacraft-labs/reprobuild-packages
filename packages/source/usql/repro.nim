## `usql` from source: the universal SQL command-line client.
##
## ## What the version pins
##
## Upstream release 0.21.6, tag `v0.21.6`, commit
## `136634b0e0396db9fedc1fd065c24d22f8615019` (a lightweight tag), the
## release `packages/interfaces/usql` realizes from upstream's archive. The
## Go module is `github.com/xo/usql`, its main package is the module root,
## and `go.mod` says `go 1.26.1` with no `toolchain` line.
##
## The source is a `git archive` of that commit rather than GitHub's tag
## archive. Upstream publishes no source checksum, and the digest below is
## over bytes taken here: `git archive --format=tar HEAD` of a depth-1 fetch
## of the commit (git 2.43.0, 2026-12-10), the command the fetch edge runs.
## The module closure is pinned by the `go.sum` inside it, as for every Go
## recipe here (see `go_package`); sum.golang.org records the module as
## `h1:H17R2Ba1FiPSsCLadUVA95BhPhrqljJZQTwqAlqyEE8=`.
##
## ## What is built
##
## Upstream's release tags (`build.sh`): `most`, the SQLite feature tags and,
## on Linux, `no_adodb` (go-adodb is Windows-only). Its ldflags stamp
## `text.CommandName` and `text.CommandVersion`, so `usql --version` prints
## `usql 0.21.6`. cgo is on: the SQLite driver (mattn/go-sqlite3) compiles
## the SQLite amalgamation it carries, so a C compiler is a build input; the
## build links glibc only.
##
## One deviation from upstream and nixpkgs, both of which link DuckDB:
## `no_duckdb` by default. usql's DuckDB driver links prebuilt static
## archives (about 131 MB of `.a` files shipped inside the
## `duckdb-go-bindings` Go module), which is not a from-source build and
## needs a C++ runtime. `duckdbDriver = true` adds it back; the catalog's own
## `duckdb` is the shell for DuckDB files meanwhile.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/us/usql/package.nix` (0.21.6): `buildGo126Module`,
## the same tag list and ldflags (`-s -w -X ...text.CommandVersion`),
## `unixodbc` and `icu` as build inputs, `excludedPackages = [ "impala" ]`.
## Its unixODBC is for the standalone `drivers/odbc` package that `./...`
## compiles (the `most` tag set does not include odbc) and nothing in the tag
## set uses the system ICU, so neither is needed when only the root package
## is built, which is what this recipe does; `excludedPackages` likewise only
## concerns `./...`. Spack has no usql package. Mirrored as a configurable:
## `duckdbDriver` (default off, see above).
##
## Build status: see `UsqlBuildStatus`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  UsqlVersion* = "0.21.6"
  UsqlCommit* = "136634b0e0396db9fedc1fd065c24d22f8615019"
  UsqlGitUrl* = "https://github.com/xo/usql"
  UsqlArchiveSha256* =
    "9a1f3ebfa5f771bb3fb2f3fb250b80465824230137bd7e5b253b3dbf0249814f"
    ## `git archive --format=tar <commit> | sha256sum`, 1 495 040 bytes.
  UsqlTreeId* = "edfa28d24542c10197bbd05223beb54c0130c53b"
    ## `git rev-parse <commit>^{tree}`, whatever git wrote the archive.
  UsqlBuildStatus* = "not built"
  UsqlLdflags* = "-s -w -X github.com/xo/usql/text.CommandName=usql " &
    "-X github.com/xo/usql/text.CommandVersion=" & UsqlVersion
  UsqlReleaseTags* = @[
    # build.sh's TAGS, then `no_adodb` it adds on Linux.
    "most", "sqlite_app_armor", "sqlite_fts5", "sqlite_introspect",
    "sqlite_json1", "sqlite_math_functions", "sqlite_stat4",
    "sqlite_vtable", "no_adodb",
  ]
  UsqlDuckdbDriverKey* = "package.usqlSource.duckdbDriver"

func usqlTags*(duckdbDriver: bool = false): seq[string] =
  result = UsqlReleaseTags
  if not duckdbDriver:
    result.add("no_duckdb")

proc usqlRequestedTags*(): seq[string] =
  usqlTags(duckdbDriver = readConfigurable[bool](UsqlDuckdbDriverKey))

package usqlSource:
  versions:
    "0.21.6":
      sourceRevision = UsqlCommit
      sourceUrl = UsqlGitUrl
      sourceRepository = UsqlGitUrl

  fetch:
    gitUrl: UsqlGitUrl
    gitRevision: UsqlCommit
    sha256: UsqlArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.26.1`: a minimum.
    "go >=1.26.1"
    # cgo: mattn/go-sqlite3 compiles its bundled SQLite.
    "gcc >=11"
    # The source is a `git archive` of the release commit.
    "git"

  config:
    ## Link usql's DuckDB driver, which ships as prebuilt static archives
    ## inside its Go module (upstream and nixpkgs link it). Off: every
    ## linked line of C is compiled here.
    duckdbDriver: bool = false

  executable usql:
    discard

  build:
    setCurrentOwningPackageOverride("usqlSource")
    try:
      let pkg = go_package(
        binaryName = "usql",
        mainPackage = ".",
        ldflags = UsqlLdflags,
        tags = usqlRequestedTags(),
        cgo = true)
      discard pkg.executable("usql")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
