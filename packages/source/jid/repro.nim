## `jid` from source: the JSON incremental digger, built from the tag
## `v1.1.3` as one pure-Go, statically linked executable.
##
## ## What the version pins
##
## 1.1.3, the version `packages/interfaces/jid` fetches as release archives:
## an alternative realization of one package, not a second package.
##
## The source is GitHub's archive of the tag `v1.1.3` (commit e5c5a9dd787c),
## which wraps the tree in one `jid-1.1.3/` directory. Upstream attaches no
## source archive to the release; its `checksums.txt` covers the binary
## archives only. The SHA-256 below was computed over bytes downloaded on
## 2026-12-10 from Void Linux's source mirror, which keeps the file its
## `jid` template fetches from this URL; the copy is identical to
## `git archive` of the tag, and Void's template, Homebrew and MacPorts pin
## the GitHub URL at the same digest.
##
## `go.mod` says `go 1.20`, a language-version floor below the catalog's Go,
## so `nativeBuildDeps` asks for the floor every Go recipe here shares (see
## `packages/source/addlicense`). The version is a constant in
## `cmd/jid/jid.go`, so the build stamps nothing: `jid --version` prints
## `jid version v1.1.3`.
##
## ## How it is built, and from what prior art
##
## nixpkgs (`pkgs/by-name/ji/jid/package.nix` at nixpkgs master
## c74babbe8f52, version 1.1.3) builds the module's one command with
## `ldflags = [ "-s" "-w" ]` and exposes no override options. Upstream's
## release (`.goreleaser.yml`) builds `./cmd/jid/jid.go` with cgo off and the
## same `-s -w`. This recipe builds the same command the same way: cgo off
## is what `go_package` always does, and `-s -w` is passed below. The
## `go generate ./...` step upstream's release runs first has nothing to
## generate in this tree. Spack has no jid package.
##
## ## Build status
##
## Built in the cloud sandbox (V2) on 2026-12-10: a path-mode `repro build`
## of this directory with Go 1.27.4 produced a static, stripped `jid`,
## which reports `jid version v1.1.3` and refuses malformed input. Driven
## through a pseudo-terminal, it took the query `.a.b` and, on Enter,
## printed the value that query selects. That build did not download the
## archive: the sandbox cannot reach GitHub's archive endpoint, so the fetch
## cache was seeded with Void Linux's copy of the same bytes, which the
## fetch step's digest check accepted. The contract test beside this file
## checks the pins, the toolchain floor and the flags.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JidVersion* = "1.1.3"
  JidCommit* = "e5c5a9dd787c6b02e0741b6e1fbc30cc37a83987"
    ## The commit the `v1.1.3` tag names; recorded for review only.
  JidSourceUrl* = "https://github.com/simeji/jid/archive/refs/tags/v" &
    JidVersion & ".tar.gz"
  JidSourceSha256* =
    "5d1092316e13eb3029a76ffd749cf1ad8642511fe3762f00635feea32d24b7d1"
  JidMainPackage* = "./cmd/jid"
  JidLdflags* = "-s -w"
    ## nixpkgs' and upstream's release flags: no symbol table, no DWARF.

package jidSource:
  versions:
    "1.1.3":
      sourceRevision = "v" & JidVersion
      sourceUrl = JidSourceUrl
      sourceRepository = "https://github.com/simeji/jid.git"

  fetch:
    url: "https://github.com/simeji/jid/archive/refs/tags/v1.1.3.tar.gz"
    sha256: "5d1092316e13eb3029a76ffd749cf1ad8642511fe3762f00635feea32d24b7d1"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.20`, a language-version floor rather than a
    # toolchain pin; building with the catalog's current Go keeps one
    # toolchain across every Go package here. cgo is off, so Go is the
    # whole toolchain.
    "go >=1.23"

  config:
    discard

  executable jid:
    discard

  build:
    setCurrentOwningPackageOverride("jidSource")
    try:
      let pkg = go_package(
        binaryName = "jid",
        mainPackage = JidMainPackage,
        ldflags = JidLdflags,
      )
      discard pkg.executable("jid")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
