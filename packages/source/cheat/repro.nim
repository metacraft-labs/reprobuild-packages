## `cheat` from source: interactive cheatsheets on the command line.
##
## Built in the cloud sandbox (V2): a path-mode build with Go 1.26 produced a
## static `cheat` that reports version 5.1.0.
##
## ## What the version pins
##
## 5.1.0, tag `5.1.0` (commit e2aa2d3611a02593a71cbf645050424228c0e8b0),
## the latest release. Upstream publishes no checksums. The SHA-256 below was
## computed over a copy of the GitHub tag archive downloaded from FreeBSD's
## distfile cache (2026-12-10); FreeBSD's `misc/cheat`, Homebrew and the AUR
## record the same SHA-256 for this exact archive, and
## `git archive --prefix=cheat-5.1.0/ 5.1.0 | gzip -n` over the upstream tag
## reproduces the same bytes.
##
## ## Build shape
##
## The module `github.com/cheat/cheat` declares `go 1.26`, hence the floor
## on the toolchain. The command is `./cmd/cheat`, and its version is a
## constant in `main.go`, so there is no version stamp to set. `cgo` stays
## off, as upstream's Makefile builds it.
##
## The archive vendors its dependencies; the catalog's Go shape instead
## downloads the same 30 modules and verifies each against the `go.sum` in
## the archive. Upstream's Makefile links with `-s -w`; this recipe keeps the
## catalog's Go shape, which does not strip, like nixpkgs' `buildGoModule`.
##
## nixpkgs (`pkgs/by-name/ch/cheat/package.nix`) also installs `doc/cheat.1`
## and shell completions it generates by running the built binary; the
## recipe publishes the command only. nixpkgs exposes no override arguments
## and Spack has no cheat package, so there is no option to mirror.
##
## Cheatsheets are not bundled: `cheat --init` writes a configuration, and
## the community sheets are fetched by the user.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CheatVersion* = "5.1.0"
  CheatSourceUrl* = "https://github.com/cheat/cheat/archive/refs/tags/" &
    CheatVersion & ".tar.gz"
  CheatSourceSha256* =
    "5ef8864dacb5b37268d7d26cd01f74b99a33b2e5eb5b290e4221358410c99db4"
  CheatSourceRepository* = "https://github.com/cheat/cheat.git"
  CheatNativeBuildDeps* = ["go >=1.26"]

package cheatSource:
  versions:
    "5.1.0":
      # Upstream's tags carry no `v` prefix.
      sourceRevision = CheatVersion
      sourceUrl = CheatSourceUrl
      sourceRepository = CheatSourceRepository

  fetch:
    url: CheatSourceUrl
    sha256: CheatSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26`; `cgo` is off, so the Go toolchain is the
    # whole build toolchain.
    "go >=1.26"

  config:
    discard

  executable cheat:
    discard

  build:
    setCurrentOwningPackageOverride("cheatSource")
    try:
      let pkg = go_package(binaryName = "cheat",
                           mainPackage = "./cmd/cheat")
      discard pkg.executable("cheat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
