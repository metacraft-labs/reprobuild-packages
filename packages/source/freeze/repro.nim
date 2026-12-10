## `freeze` from source: Charm's renderer of code and terminal output to
## images (charmbracelet/freeze), as one static, pure-Go executable.
##
## ## What the version pins
##
## freeze 0.2.2, the release `packages/interfaces/freeze` realizes from
## upstream's binaries: an alternative realization of one package, not a
## second package.
##
## The source is upstream's own release source archive,
## `freeze-0.2.2.tar.gz` from the GitHub release, which goreleaser cuts from
## the tag (commit `FreezeCommit`). Its SHA-256 is the one upstream's
## `checksums.txt` for the release lists; the archive was downloaded and the
## digest recomputed to match (2026-12-10). Its files are the tag's tree
## byte for byte, except the 28 Git LFS images under `test/golden/png/` and
## `tapes/`, which the archive carries resolved; the build reads none of
## them. The archive has no `<repo>-<version>` directory, so nothing is
## stripped.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10: a path-mode
## `repro build packages/source/freeze` on x86_64 Linux with Go 1.26.11,
## and the build-output test beside this recipe ran the result.
##
## ## How it is built
##
## `go_package` with the main package at the module root and cgo off, as
## upstream's release build has it (`CGO_ENABLED=0`). The ldflags are
## upstream's too (charmbracelet/meta `goreleaser-simple.yaml`): `-s -w`,
## `main.Version=v0.2.2` and `main.CommitSHA`, so `freeze --version` prints
## `freeze version v0.2.2 (80921ba)`, what the archive realization prints.
## nixpkgs (`charm-freeze`) stamps the bare `0.2.2` and no commit; the
## recipe follows upstream so the two realizations of this package agree.
## Upstream also passes `-X main.CommitDate`, which names no variable in
## this release and is left out.
##
## `go.mod` says `go 1.24.0` with `toolchain go1.24.1`. The `toolchain` line
## is a floor too: an older `go` would try to download go1.24.1, so
## `nativeBuildDeps` asks for at least that.
##
## ## What it needs at run time
##
## Nothing for SVG output. PNG output runs `rsvg-convert` when one is on
## `PATH`, and otherwise rasterises in process with resvg compiled to
## WebAssembly (the `kanrichan/resvg-go` module, which embeds a prebuilt
## `resvg.wasm.gz` and runs it with the pure-Go wazero runtime). The
## JetBrains Mono fonts and the bundled configurations are embedded with
## `go:embed`. WebP is advertised but not implemented in 0.2.2: any output
## name not ending in `.png` gets SVG.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ch/charm-freeze/package.nix`: `buildGoModule` with
## `-s -w -X main.Version`, `excludedPackages = [ "test/input" ]` and the
## tests on. It exposes no override arguments or feature flags, so there is
## no option to mirror in `config:`. Spack has no freeze package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FreezeVersion* = "0.2.2"
  FreezeCommit* = "80921ba68140be487382d91b40545ce9044a31b8"
    ## The commit `refs/tags/v0.2.2` names (2025-04-01T23:34:48Z).
  FreezeSourceUrl* =
    "https://github.com/charmbracelet/freeze/releases/download/v" &
    FreezeVersion & "/freeze-" & FreezeVersion & ".tar.gz"
  FreezeSourceSha256* =
    "804b521da4647e008c033aeabc5f6a8ab2e04c1849ba322620ae54c177ae2494"
  FreezeLdflags* =
    "-s -w" &
    " -X main.Version=v" & FreezeVersion &
    " -X main.CommitSHA=" & FreezeCommit

package freezeSource:
  versions:
    "0.2.2":
      sourceRevision = "v" & FreezeVersion
      sourceUrl = FreezeSourceUrl
      sourceRepository = "https://github.com/charmbracelet/freeze.git"

  fetch:
    url: FreezeSourceUrl
    sha256: FreezeSourceSha256
    # goreleaser's source archive holds the tree at its root, with no
    # `<repo>-<version>` directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    # `go 1.24.0` plus `toolchain go1.24.1` in `go.mod`.
    "go >=1.24.1"

  config:
    discard

  executable freeze:
    discard

  build:
    setCurrentOwningPackageOverride("freezeSource")
    try:
      let pkg = go_package(
        binaryName = "freeze",
        # The main package is the module root; `test/input` is a second
        # `package main` that only upstream's tests build.
        mainPackage = ".",
        ldflags = FreezeLdflags,
        cgo = false)
      discard pkg.executable("freeze")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
