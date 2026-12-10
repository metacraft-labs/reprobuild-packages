## `goreman` from source: goreman, a Go clone of foreman that starts the
## processes a `Procfile` lists.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## `repro build` with Go 1.26.10 from go.dev's release archive, then
## `goreman version` (`0.3.19`) and a sample Procfile.
##
## ## What the version pins
##
## 0.3.19, upstream's latest stable release (2026-07-08) and the version
## `packages/interfaces/goreman` fetches as a release binary: this recipe is
## another realization of that package, not a second package.
##
## The source is GitHub's tag archive for v0.3.19 (tag commit
## 8dfcd111790c538492ea0f6ac4ea5c8087bfe26b). Upstream publishes no checksum
## for it. The SHA-256 below was computed over bytes downloaded here: the
## tag fetched with git and archived with `git archive` and `gzip -n`, which
## reproduces GitHub's archive byte for byte (GitHub's archive endpoint did
## not answer from the machine that computed it). Homebrew records the same
## SHA-256 for the GitHub URL.
##
## ## How it builds
##
## The Go module is `github.com/mattn/goreman`, with its main package at the
## module root; `go.mod` says `go 1.25.0`. cgo is off, so the executable is
## static; upstream's own Linux binary is built with cgo and linked against
## glibc, though no package of the module imports `C`. The version
## `goreman version` prints is a constant in `main.go`, so there is nothing
## to stamp: upstream's `-X main.revision` names a constant too, and the
## linker cannot set one.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/go/goreman/package.nix` (0.3.19) builds the module
## root with ldflags `-s -w`, and so does this recipe. Nixpkgs also runs
## upstream's tests in its check phase; `go_package` has no test step, so
## they do not run here (they bind fixed local ports and time out at one
## second). Spack has no package for this tool. Neither exposes an override
## flag or a variant, so the recipe declares no options.
##
## Each Procfile entry runs through `/bin/sh -c`, a path the program
## hard-codes and the host provides; nothing else is needed at run time.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GoremanVersion* = "0.3.19"
  GoremanSourceRepository* = "https://github.com/mattn/goreman"
  GoremanSourceUrl* = GoremanSourceRepository & "/archive/refs/tags/v" &
    GoremanVersion & ".tar.gz"
  GoremanSourceSha256* =
    "d5076b8844a4e29815b557927c326d8683ca4a91c8b3ffdad6fd33f238149e43"
  GoremanMainPackage* = "."
  GoremanLdflags* = "-s -w"
  GoremanNativeBuildDeps* = [
    "go >=1.25",
  ]

package goremanSource:
  versions:
    "0.3.19":
      sourceRevision = "v" & GoremanVersion
      sourceUrl = GoremanSourceUrl
      sourceRepository = GoremanSourceRepository

  fetch:
    url: GoremanSourceUrl
    sha256: GoremanSourceSha256
    # A GitHub tag archive wraps its tree in one `goreman-<version>`
    # directory; one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.25"

  config:
    discard

  executable goreman:
    discard

  build:
    setCurrentOwningPackageOverride("goremanSource")
    try:
      let pkg = go_package(
        binaryName = "goreman",
        mainPackage = GoremanMainPackage,
        ldflags = GoremanLdflags,
      )
      discard pkg.executable("goreman")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
