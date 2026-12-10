## `goat` from source: ASCII-art diagrams to SVG, built with Go.
##
## Realizes `packages/interfaces/goat`. Upstream is `github.com/blampe/goat`;
## the Go module has the same path and the command lives at `./cmd/goat`.
## The module also has two other `main` packages, `./cmd/goldmark` and
## `./cmd/tmpl-expand`, which regenerate upstream's README and are not what
## this package publishes. nixpkgs' `goat` sets no `subPackages` and so
## installs all three; this recipe builds the command alone.
##
## ## What the version pins
##
## 0.5.1, upstream's newest release: the lightweight tag `v0.5.1` on commit
## `6d4db359c601eae6efa1fcd94601fa1793e114d5` (2026-01-09), which is also
## the tip of `main`. The pinned nixpkgs still carries 0.2.0, so the Nix
## realization of the interface lags this one.
##
## ## Where the digest comes from
##
## Upstream publishes no checksum for the tag archive. The SHA-256 below is
## over bytes produced here: the tag's commit fetched with git and archived
## the way GitHub serves a tag (`git archive --format=tar
## --prefix=goat-0.5.1/ v0.5.1 | gzip -cn`; 156107 bytes, tree
## `c1dacf20c07b1fce0e1be8e3fe396ca689241ef3`). GitHub's archive endpoint
## itself did not answer from the machine that took it. The same command
## reproduces, byte for byte, the archive digest `packages/source/shfmt`
## took from GitHub's download, and the unpacked tree hashes to nixpkgs'
## `fetchFromGitHub` pin for `v0.5.1` (NAR
## `sha256-aWfopBdr5YC/nksp4wi32OUPUR1vPp36FLlMVSMi4/8=`).
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`). `go.mod` requires seven modules; the only one linked into
## `goat` is `github.com/tdewolff/parse/v2` (the others are README tooling
## and test helpers). Nothing in the module uses cgo.
##
## ## No version stamp
##
## The command has no version flag and no version variable, so there is no
## `-X` to pass; nixpkgs passes no `ldflags` either. A smoke run renders a
## diagram instead (`goat -i in.txt -o out.svg`, output starting `<svg`).
##
## Built in the cloud sandbox (V2): `repro build packages/source/goat
## --tool-provisioning=path` with Go 1.27.4 gave a static `goat` whose
## embedded build information names `github.com/tdewolff/parse/v2` as its
## one dependency, and it rendered a fixture to an SVG document.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GoatVersion* = "0.5.1"
  GoatCommit* = "6d4db359c601eae6efa1fcd94601fa1793e114d5"
  GoatArchiveUrl* = "https://github.com/blampe/goat/archive/refs/tags/v" &
    GoatVersion & ".tar.gz"
  GoatArchiveSha256* =
    "83ba5f079c8e5464fb8838127af70f477a54eb9eaf979d04abcd5f57c7db4a1c"

package goatSource:
  versions:
    "0.5.1":
      sourceRevision = "v" & GoatVersion
      sourceUrl = GoatArchiveUrl
      sourceRepository = "https://github.com/blampe/goat.git"

  fetch:
    url: GoatArchiveUrl
    sha256: GoatArchiveSha256
    # A GitHub tag archive wraps its tree in one `goat-0.5.1/` directory;
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: `cgo` stays off, so no C compiler is involved.
    # 1.25 is the `go` directive of upstream's `go.mod`.
    "go >=1.25"

  config:
    discard

  executable goat:
    discard

  build:
    setCurrentOwningPackageOverride("goatSource")
    try:
      let pkg = go_package(
        binaryName = "goat",
        mainPackage = "./cmd/goat",
      )
      discard pkg.executable("goat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
