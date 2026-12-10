## `textql` from source: SQL over CSV and TSV files.
##
## textql loads delimited text files, and standard input when it is not a
## terminal, into an in-memory SQLite database with one table per file,
## runs the given SQL statements, and writes the result as delimited text
## or as a table.
##
## ## What the version pins
##
## Upstream's newest release is 2.0.3 (2015-12-16), and that tree predates
## Go modules: it has no `go.mod`, so `go_package`, which downloads the
## module closure and checks it against `go.sum`, cannot build it. This
## recipe pins upstream's newest commit instead (`TextqlCommit`,
## 2021-07-06, 60 commits after 2.0.3), which adds `go.mod` and `go.sum`.
## Nixpkgs (`pkgs/by-name/te/textql`, as `unstable-2021-07-06`) and FreeBSD
## (`textproc/textql`, as `g20210706`) package the same commit. Upstream's
## `VERSION` file still reads 2.0.3 there, the build stamps it, and the
## executable reports it, so the version below is 2.0.3 and
## `sourceRevision` records the commit, as `packages/source/nim-fork` does.
##
## The fetch pins GitHub's archive of the commit. Its SHA-256 was computed
## over that archive as reproduced from the upstream commit, because the
## authoring sandbox cannot download from codeload.github.com: `git archive
## --format=tar --prefix=textql-<commit>/ <commit> | gzip -cn` from a clone.
## The same command reproduces the digest FreeBSD's port records for
## GitHub's archive of this commit under its short name (`fca00ec`), the
## digest Homebrew recorded for the 2.0.3 tag archive, and the tag-archive
## digests this catalog already pins for shfmt 3.12.0 and addlicense 1.2.0.
## Upstream publishes no checksum for its source.
##
## ## How it is built
##
## As upstream's Makefile builds its releases: the `./textql` command with
## `-X main.VERSION=2.0.3`, which is what `textql -version` prints, and
## `-s`; this recipe adds `-w`. Nixpkgs passes no version stamp, so its
## build prints an empty version. cgo is on, because SQLite is
## mattn/go-sqlite3 with the SQLite amalgamation it bundles (a C compiler
## is the only C dependency) and there is no pure-Go fallback. Each
## connection tries to load an optional `libgo-sqlite3-extension-functions`
## SQLite extension and ignores the failure; this static executable never
## finds one.
##
## `go_package(staticCgo = true)` makes zig the C compiler and linker for
## the host CPU's musl and links statically, as `packages/source/prysm`
## does, so the executable runs on any Linux host. Neither Nixpkgs nor
## Spack offers a build option for this package, so `config:` declares
## none.
##
## `go.mod` declares `go 1.13`, a minimum toolchain. The module closure is
## pinned by the `go.sum` inside the archive, verified by `go mod
## download`; see `go_package` and `packages/source/shfmt`.
##
## ## Status
##
## Not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TextqlVersion* = "2.0.3"
    ## Upstream's `VERSION` file at `TextqlCommit`.
  TextqlCommit* = "fca00ecc76c8d9891b195ad2c1359d39f0213604"
    ## Upstream's newest commit, 2021-07-06.
  TextqlSourceUrl* =
    "https://github.com/dinedal/textql/archive/" & TextqlCommit & ".tar.gz"
  TextqlSourceSha256* =
    "cc4b9af515ee1357757d0e4cbd1da2813e4487b39f4994f0374f6b4533df32ec"
  TextqlMainPackage* = "./textql"
  TextqlLdflags* = "-s -w -X main.VERSION=" & TextqlVersion

package textqlSource:
  versions:
    "2.0.3":
      sourceRevision = TextqlCommit
      sourceUrl = TextqlSourceUrl
      sourceRepository = "https://github.com/dinedal/textql.git"

  fetch:
    url: TextqlSourceUrl
    sha256: TextqlSourceSha256
    # A GitHub commit archive wraps its tree in one `<repo>-<commit>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.13`: a minimum, not a preference.
    "go >=1.13"
    # The C compiler and linker of the static cgo build, for the SQLite
    # amalgamation mattn/go-sqlite3 bundles.
    "zig >=0.13 <0.14"

  config:
    discard

  executable textql:
    discard

  build:
    setCurrentOwningPackageOverride("textqlSource")
    try:
      let pkg = go_package(
        binaryName = "textql",
        mainPackage = TextqlMainPackage,
        ldflags = TextqlLdflags,
        staticCgo = true)
      discard pkg.executable("textql")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
