## `autorestic` from source: the restic configuration front end, one
## pure-Go executable.
##
## autorestic (cupcakearmy/autorestic) reads `.autorestic.yml` and runs
## `restic` for every location and backend it names. It does not contain
## restic: the `restic` executable must be on `PATH` when it runs (see
## `packages/interfaces/autorestic`).
##
## Status: built in the cloud sandbox (V2). `repro build
## --tool-provisioning=path`, with Go 1.24.7, built it in 2 minutes
## (2026-12-10), a static executable; `autorestic --version` printed
## `autorestic version 1.8.3`.
##
## ## What the version pins
##
## 1.8.3, upstream's newest release tag (commit
## 592d1093ace8cb893cb215d73a97fb41dc11dfe8, 2024-08-28), and the version
## nixpkgs carries at the catalog's pinned revision. The version string is a
## constant in the source (`internal/config.go`, `VERSION`), so the build
## needs no `-X` stamp; upstream's own `build/build.go` passes none either.
##
## ## Where the source digest comes from
##
## GitHub's archive endpoint refused the sandbox this recipe was written in,
## so `AutoresticSourceSha256` was computed over the tag archive as
## `git archive` produces it from a clone at the tag commit:
##
##     git archive --format=tar --prefix=autorestic-1.8.3/ v1.8.3 | gzip -cn
##
## It equals the SHA-256 that Homebrew's `autorestic` formula publishes for
## this same URL, which Homebrew took over the bytes GitHub serves. Upstream
## publishes no checksum for its source.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Toolchain
##
## `go.mod` declares `go 1.21`, with no `toolchain` line, so any catalog Go
## from 1.21 on builds it. Upstream builds with `CGO_ENABLED=0`, and no
## package it imports needs cgo, so no C compiler is involved.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/au/autorestic/package.nix` at
## 9191d4455f789bd4cfb54cf629f44ab75a88dd60 (1.8.3) builds with
## `buildGoModule` and no `ldflags`, build tags or patches, and does not
## wrap `restic` in; this recipe builds the same, limited to the main
## package (nixpkgs' default also builds upstream's `build` release helper,
## a second `package main`). nixpkgs additionally installs shell
## completions it generates by running the built program; this recipe
## installs only the executable. nixpkgs exposes no option to mirror, and
## Spack has no `autorestic` package (spack-packages
## e5b03c0c3eaf569a37532123279fefe079da17aa).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AutoresticVersion* = "1.8.3"
  AutoresticSourceUrl* =
    "https://github.com/cupcakearmy/autorestic/archive/refs/tags/v" &
    AutoresticVersion & ".tar.gz"
  AutoresticSourceSha256* =
    "2f9ccdb83621530ebda4d22373554af45eeb550d32924a82249dbc66cb867726"

package autoresticSource:
  versions:
    "1.8.3":
      sourceRevision = "v" & AutoresticVersion
      sourceUrl = AutoresticSourceUrl
      sourceRepository = "https://github.com/cupcakearmy/autorestic.git"

  fetch:
    url: AutoresticSourceUrl
    sha256: AutoresticSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. The
    # floor is `go.mod`'s `go 1.21` line, a minimum toolchain since Go 1.21.
    "go >=1.21"

  config:
    discard

  executable autorestic:
    discard

  build:
    setCurrentOwningPackageOverride("autoresticSource")
    try:
      # The module's one main package is at its root (`main.go`), which is
      # what upstream's `go build ./main.go` compiles.
      let pkg = go_package(binaryName = "autorestic", mainPackage = ".")
      discard pkg.executable("autorestic")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `restic` is needed at run time and found on `PATH`; the catalog has no
    # `restic` identity to name here yet.
    discard
