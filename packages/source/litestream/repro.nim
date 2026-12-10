## `litestream` from source: continuous SQLite replication.
##
## ## What the version pins
##
## Upstream release 0.5.20, tag `v0.5.20`, commit
## `f0d0c5de5cb274932a64e719302478e2710988ba` (a lightweight tag), the
## release `packages/interfaces/litestream` realizes from upstream's archive.
## The Go module is `github.com/benbjohnson/litestream` and the command is
## `./cmd/litestream`.
##
## The source is a `git archive` of that commit rather than GitHub's tag
## archive. Upstream's `checksums.txt` covers its binaries only, and the
## digest below is over bytes taken here: `git archive --format=tar HEAD` of
## a depth-1 fetch of the commit (git 2.43.0, 2026-12-10), the command the
## fetch edge runs. The module closure is pinned by the `go.sum` inside it;
## sum.golang.org records the module as
## `h1:PWeJ4vREYekQgerR0wsWzErVf91bHvDOY+xcYtvFOzA=`.
##
## ## The Go toolchain
##
## `go.mod` says `go 1.26.0` and `toolchain go1.26.12`. The `go` line is the
## minimum, declared below; the `toolchain` line is upstream's preference.
## Under `GOTOOLCHAIN=local` the catalog's Go builds the module as is; under
## `GOTOOLCHAIN=auto` (go.dev's own `go.env` default) a Go older than
## 1.26.12 would fetch go1.26.12 from the module proxy during the download
## step. `go_package` does not set the variable today.
##
## ## What is built
##
## Upstream's release build (`.goreleaser.yml`): `CGO_ENABLED=0`, no tags,
## ldflags `-s -w -X main.Version=0.5.20`, so `litestream version` prints
## `0.5.20`. Since 0.5 the SQLite driver is modernc.org/sqlite, pure Go, so
## no C compiler is involved. Only `./cmd/litestream` is built: the module's
## other commands are a cgo test harness (mattn/go-sqlite3) and a cgo
## `c-archive` VFS extension behind the `vfs` tag.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/li/litestream/package.nix` (0.5.19): `buildGoModule`
## with the same ldflags (`-s -w -X main.Version=<version>`), building every
## `cmd/*` by default. Spack `litestream/package.py` (0.3.13): `GoPackage`
## with `build_directory = "cmd/litestream"` and `go@1.21:`, which is the one
## command this recipe builds too. Neither exposes configuration options.
##
## Build status: see `LitestreamBuildStatus`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LitestreamVersion* = "0.5.20"
  LitestreamCommit* = "f0d0c5de5cb274932a64e719302478e2710988ba"
  LitestreamGitUrl* = "https://github.com/benbjohnson/litestream"
  LitestreamArchiveSha256* =
    "a728c1b80f6c6e9b69c7248ada28f8f1fb754b42408c684302947367d46a1c74"
    ## `git archive --format=tar <commit> | sha256sum`, 4 730 880 bytes.
  LitestreamTreeId* = "3e9850b39beef68fc4d1eb527735bd7fe6b26d1d"
    ## `git rev-parse <commit>^{tree}`, whatever git wrote the archive.
  LitestreamBuildStatus* = "not built"
  LitestreamLdflags* = "-s -w -X main.Version=" & LitestreamVersion

package litestreamSource:
  versions:
    "0.5.20":
      sourceRevision = LitestreamCommit
      sourceUrl = LitestreamGitUrl
      sourceRepository = LitestreamGitUrl

  fetch:
    gitUrl: LitestreamGitUrl
    gitRevision: LitestreamCommit
    sha256: LitestreamArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum. cgo is off, so no C compiler.
    "go >=1.26"
    # The source is a `git archive` of the release commit.
    "git"

  config:
    discard

  executable litestream:
    discard

  build:
    setCurrentOwningPackageOverride("litestreamSource")
    try:
      let pkg = go_package(
        binaryName = "litestream",
        mainPackage = "./cmd/litestream",
        ldflags = LitestreamLdflags)
      discard pkg.executable("litestream")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
