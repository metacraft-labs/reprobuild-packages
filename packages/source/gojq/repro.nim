## `gojq` from source: the pure-Go jq, built from the tag `v0.12.20` as one
## statically linked executable.
##
## ## What the version pins
##
## 0.12.20, the version `packages/interfaces/gojq` fetches as release
## archives: an alternative realization of one package, not a second
## package.
##
## The source is GitHub's archive of the tag `v0.12.20` (commit
## e7c14eca0339), which wraps the tree in one `gojq-0.12.20/` directory.
## Upstream attaches no source archive to the release and publishes no
## checksums. The SHA-256 below was computed over bytes downloaded on
## 2026-12-10 from Debian's archive (`gojq_0.12.20.orig.tar.gz`, whose
## digest Debian's `gojq_0.12.20-1.dsc` records) and from Alpine's distfiles
## mirror. Both copies are identical to each other and to `git archive` of
## the tag, so they are this tag archive unmodified, and MacPorts, the AUR,
## Termux and conda-forge pin the GitHub URL at the same digest.
##
## `go.mod` says `go 1.24.0`, a minimum toolchain, which is what
## `nativeBuildDeps` asks for. The version is a constant in `cli/cli.go`; the
## revision beside it is stamped at build time, see below.
##
## ## How it is built, and from what prior art
##
## nixpkgs (`pkgs/by-name/go/gojq/package.nix` at nixpkgs master
## c74babbe8f52, version 0.12.20) builds the module's one command with
## `ldflags = [ "-s" "-w" ]` and exposes no override options. Upstream's
## release build (the Makefile's `cross` target) passes the same `-s -w` and
## also stamps `-X github.com/itchyny/gojq/cli.revision=<short commit>`,
## which nixpkgs leaves out, so its `gojq --version` reports `rev: HEAD`.
## This recipe stamps the revision as upstream does, the convention
## `packages/source/shfmt` set for a version upstream stamps at build time,
## so both realizations of the package print
## `gojq 0.12.20 (rev: e7c14ec/<go version>)`. The revision is a constant
## here: the build reads no git metadata. cgo is off, as `go_package` always
## has it; upstream's release build leaves it on, but gojq links no cgo code,
## so its Linux executables are static all the same. Spack has no gojq
## package.
##
## Not built here: the zsh completion `_gojq`, which nixpkgs installs and the
## release archives carry; `go_package` installs executables only. The
## `gojq_debug` build tag upstream's Makefile offers for debugging is not an
## option nixpkgs exposes, and it is not set.
##
## ## Build status
##
## Built in the cloud sandbox (V2) on 2026-12-10: a path-mode `repro build`
## of this directory with Go 1.27.4 produced a static, stripped `gojq`,
## which reports `gojq 0.12.20 (rev: e7c14ec/go1.27.4)` and turns a CSV file
## into JSON and back byte for byte. That build did not download the
## archive: the sandbox cannot reach GitHub's archive endpoint, so the fetch
## cache was seeded with Debian's copy of the same bytes, which the fetch
## step's digest check accepted. The contract test beside this file checks
## the pins, the toolchain floor and the flags.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GojqVersion* = "0.12.20"
  GojqCommit* = "e7c14eca0339b4a122f9b293a114e267f8699f49"
    ## The commit the `v0.12.20` tag names; the archive carries it in its
    ## pax header, and its first seven hex digits are the stamped revision.
  GojqSourceUrl* = "https://github.com/itchyny/gojq/archive/refs/tags/v" &
    GojqVersion & ".tar.gz"
  GojqSourceSha256* =
    "7a52db203c779c88eea3ad70d6e7f10daac804e0def4198a5766a41bf6f00141"
  GojqMainPackage* = "./cmd/gojq"
  GojqRevision* = "e7c14ec"
    ## `git rev-parse --short HEAD` at the tag, which is what upstream's
    ## Makefile stamps.
  GojqLdflags* = "-s -w -X github.com/itchyny/gojq/cli.revision=" &
    GojqRevision

package gojqSource:
  versions:
    "0.12.20":
      sourceRevision = "v" & GojqVersion
      sourceUrl = GojqSourceUrl
      sourceRepository = "https://github.com/itchyny/gojq.git"

  fetch:
    url: "https://github.com/itchyny/gojq/archive/refs/tags/v0.12.20.tar.gz"
    sha256: "7a52db203c779c88eea3ad70d6e7f10daac804e0def4198a5766a41bf6f00141"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go 1.24.0` in go.mod is a minimum toolchain. cgo is off, so Go is
    # the whole toolchain.
    "go >=1.24.0"

  config:
    discard

  executable gojq:
    discard

  build:
    setCurrentOwningPackageOverride("gojqSource")
    try:
      let pkg = go_package(
        binaryName = "gojq",
        mainPackage = GojqMainPackage,
        ldflags = GojqLdflags,
      )
      discard pkg.executable("gojq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
