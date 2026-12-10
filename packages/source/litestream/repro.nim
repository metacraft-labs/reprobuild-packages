## `litestream` from source: continuous SQLite replication.
##
## ## What the version pins
##
## Upstream release 0.5.18, tag `v0.5.18`, commit
## `057d39564c75ebd67ba042410a7ffa05ad4c242d` (a lightweight tag). The Go
## module is `github.com/benbjohnson/litestream` and the command is
## `./cmd/litestream`.
##
## This is older than the 0.5.20 `packages/interfaces/litestream` realizes
## from upstream's archive, on purpose. 0.5.19 and 0.5.20 name
## `toolchain go1.26.11` and `go1.26.12` in their `go.mod`, newer than the
## catalog's Go (1.26.10), and under Go's default `GOTOOLCHAIN=auto` the
## module download step would fetch that toolchain from the module proxy and
## build with a compiler this recipe does not declare (`go_package` cannot set
## `GOTOOLCHAIN=local`). 0.5.18 says `go 1.26.0` and `toolchain go1.26.10`,
## which the catalog's Go satisfies and therefore compiles. Move to the newest
## release once the catalog carries a Go that satisfies its `toolchain` line.
##
## The source is GitHub's archive of the tag. Upstream's `checksums.txt`
## covers its binaries only, and github.com archive downloads were refused
## from the sandbox this recipe was written in (HTTP 403), so the SHA-256
## below is over bytes reproduced there the way GitHub writes the archive:
## `git archive --format=tar --prefix=litestream-0.5.18/ <commit> | gzip -n`
## (git 2.43.0, GNU gzip, 2026-12-10), the command that reproduced this
## catalog's pinned shfmt archive digest and Spack's duckdb 1.5.2 digest.
## The module closure is pinned by the `go.sum` inside it, as for every Go
## recipe here (see `go_package`).
##
## ## What is built
##
## Upstream's release build (`.goreleaser.yml`): `CGO_ENABLED=0`, no tags,
## ldflags `-s -w -X main.Version=0.5.18`, so `litestream version` prints
## `0.5.18`. Since 0.5 the SQLite driver is modernc.org/sqlite, pure Go, so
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
  LitestreamVersion* = "0.5.18"
  LitestreamCommit* = "057d39564c75ebd67ba042410a7ffa05ad4c242d"
  LitestreamArchiveUrl* =
    "https://github.com/benbjohnson/litestream/archive/refs/tags/v0.5.18.tar.gz"
  LitestreamArchiveSha256* =
    "9b81e469dbe17006fa7646c25703eeffb921a22987112b13bfe1735f4c3a23aa"
    ## 894 232 bytes; see the header for how it was taken.
  LitestreamTreeId* = "4c27fdcdae34310e97927f19f066c74ee49f9f46"
    ## `git rev-parse <commit>^{tree}`, to check a digest mismatch against.
  LitestreamGoModGo* = "1.26.0"
  LitestreamGoModToolchain* = "1.26.10"
    ## The `go` and `toolchain` lines of this release's `go.mod`. Both must
    ## be at most the catalog Go's version, or the download step switches
    ## toolchains (see the header).
  LitestreamBuildStatus* = "built in the cloud sandbox (V2)"
    ## 2026-12-10, repro 0.2.38 (reprobuild 053c9e1), path-mode tools with
    ## go 1.26.10 from its tarball arm: a static executable that printed
    ## `0.5.18` for `litestream version`.
  LitestreamLdflags* = "-s -w -X main.Version=" & LitestreamVersion

package litestreamSource:
  versions:
    "0.5.18":
      sourceRevision = "v" & LitestreamVersion
      sourceUrl = LitestreamArchiveUrl
      sourceRepository = "https://github.com/benbjohnson/litestream.git"

  fetch:
    url: "https://github.com/benbjohnson/litestream/archive/refs/tags/v0.5.18.tar.gz"
    sha256: "9b81e469dbe17006fa7646c25703eeffb921a22987112b13bfe1735f4c3a23aa"
    # A GitHub tag archive wraps its tree in one `litestream-0.5.18/`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0` and `toolchain go1.26.10`. cgo is off, so no
    # C compiler.
    "go >=1.26.10"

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
