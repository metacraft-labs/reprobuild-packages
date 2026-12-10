## `octosql` from source: a SQL query engine for files and databases.
##
## OctoSQL runs one SQL dialect over CSV, JSON, Parquet and line-oriented
## files, and over databases through its plugins, including joins across
## them. File formats are built in; database plugins are separate programs
## that `octosql plugin install` downloads at run time, and this recipe does
## not provide them.
##
## ## What the version pins
##
## 0.13.0, upstream's newest tag (`OctosqlCommit`, 2024-05-11). The fetch
## pins GitHub's tag archive. Its SHA-256 was computed over that archive as
## reproduced from the upstream tag, because the authoring sandbox cannot
## download from codeload.github.com: `git archive --format=tar
## --prefix=octosql-0.13.0/ v0.13.0 | gzip -cn` from a clone of the tag.
## The same command reproduces, byte for byte, the tag-archive digests this
## catalog already pins for shfmt 3.12.0 and addlicense 1.2.0, and the
## result equals the SHA-256 Homebrew records for this URL in its octosql
## 0.13.0 formula. Upstream publishes no checksum for its source.
##
## ## How it is built
##
## The way upstream's `.goreleaser.yml` builds its releases: cgo off, the
## `purego` build tag, and `-s -w -X github.com/cube2222/octosql/cmd.VERSION`
## set to the version, so `octosql --version` prints `0.13.0`. Nixpkgs
## (`pkgs/by-name/oc/octosql`) passes the same `-X` and `-s -w`. Neither
## Nixpkgs nor Spack offers a build option for this package, so `config:`
## declares none. With cgo off the Go toolchain links no C library, so the
## executable is static and `go` is the whole toolchain.
##
## `go.mod` declares `go 1.18`, a minimum toolchain
## (https://go.dev/doc/toolchain). The module closure is pinned by the
## `go.sum` inside the archive, verified by `go mod download`; see
## `go_package` and `packages/source/shfmt`.
##
## ## Status
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## packages/source/octosql --tool-provisioning=path` with Go 1.26.10 on
## Linux x86_64. That sandbox cannot reach codeload.github.com, so the
## source archive was placed in the fetch cache beforehand and the fetch
## step checked its SHA-256. The executable is static, prints
## `octosql version 0.13.0`, and `test_octosql_source.nim` ran the shared
## GROUP BY against it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OctosqlVersion* = "0.13.0"
  OctosqlCommit* = "4a66fe03bda9a6e0bbafe46bbef5c7a32645e2e8"
    ## The commit `refs/tags/v0.13.0` names.
  OctosqlSourceUrl* =
    "https://github.com/cube2222/octosql/archive/refs/tags/v" &
      OctosqlVersion & ".tar.gz"
  OctosqlSourceSha256* =
    "e22bdb710ca0609019b842df347990ff9aed4f3635f5308ff1acf50d093b7942"
  OctosqlMainPackage* = "."
    ## `main.go` sits at the module root.
  OctosqlTags* = @["purego"]
    ## Upstream's release tag: pure-Go code paths in the dependencies that
    ## offer assembly or unsafe variants.
  OctosqlLdflags* =
    "-s -w -X github.com/cube2222/octosql/cmd.VERSION=" & OctosqlVersion

package octosqlSource:
  versions:
    "0.13.0":
      sourceRevision = "v" & OctosqlVersion
      sourceUrl = OctosqlSourceUrl
      sourceRepository = "https://github.com/cube2222/octosql.git"

  fetch:
    url: OctosqlSourceUrl
    sha256: OctosqlSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.18`: a minimum. cgo is off, so no C compiler.
    "go >=1.18"

  config:
    discard

  executable octosql:
    discard

  build:
    setCurrentOwningPackageOverride("octosqlSource")
    try:
      let pkg = go_package(
        binaryName = "octosql",
        mainPackage = OctosqlMainPackage,
        ldflags = OctosqlLdflags,
        tags = OctosqlTags,
        cgo = false)
      discard pkg.executable("octosql")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
