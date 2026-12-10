## `overmind` from source: Overmind, a Procfile process manager that runs
## each process in a tmux window.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## `repro build` with Go 1.23.4 from go.dev's release archive, then
## `overmind --version` (`Overmind version 2.5.1`) and a sample
## Procfile run under tmux.
##
## ## What the version pins
##
## 2.5.1, upstream's latest stable release (2024-03-26). It is the only
## realization `packages/interfaces/overmind` has: upstream's Linux binary
## is a bare gzip-compressed executable, which the engine's archive
## realization does not unpack (see that interface).
##
## The source is GitHub's tag archive for v2.5.1 (tag commit
## a9907243c989baac013c705bcec415f8b82cb8c8). Upstream publishes no checksum
## for it. The SHA-256 below was computed over bytes downloaded here: the
## tag fetched with git and archived with `git archive` and `gzip -n`, which
## reproduces GitHub's archive byte for byte (GitHub's archive endpoint did
## not answer from the machine that computed it). Homebrew records the same
## SHA-256 for the GitHub URL.
##
## ## How it builds
##
## The Go module is `github.com/DarthSim/overmind/v2`, with its main package
## at the module root; `go.mod` says `go 1.21`. cgo is off, as in upstream's
## release build, so the executable is static. The version
## `overmind --version` prints is a constant in the source, so there is
## nothing to stamp.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/ov/overmind/package.nix` (2.5.1) builds the module
## root without ldflags and lets its strip phase drop the symbol table and
## debug data; this recipe has no strip phase and passes `-s -w` instead,
## upstream's own release flags, for the same result. Nixpkgs wraps the
## executable so that `tmux` and `which` are on its PATH. This recipe
## declares `tmux` as its runtime dependency instead, since a `go_package`
## installs no wrapper; it does not declare `which`, which overmind stopped
## running in 2.4.0 (it now checks for tmux with `tmux -V`). Spack has no
## package for this tool. Nixpkgs's `tmux` and `which` inputs can be
## overridden, but it has no flag or variant that changes the build, so the
## recipe declares no options.
##
## Each process runs from a generated script whose first line is
## `#!/usr/bin/env sh`, a path the host provides.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OvermindVersion* = "2.5.1"
  OvermindSourceRepository* = "https://github.com/DarthSim/overmind"
  OvermindSourceUrl* = OvermindSourceRepository & "/archive/refs/tags/v" &
    OvermindVersion & ".tar.gz"
  OvermindSourceSha256* =
    "d616b89465d488878ed2e1f79e66f8af5b5c2f1d3cf75c2b08e04fb04752d187"
  OvermindMainPackage* = "."
  OvermindLdflags* = "-s -w"
  OvermindNativeBuildDeps* = [
    "go >=1.21",
  ]
  OvermindRuntimeDeps* = [
    "tmux",
  ]

package overmindSource:
  versions:
    "2.5.1":
      sourceRevision = "v" & OvermindVersion
      sourceUrl = OvermindSourceUrl
      sourceRepository = OvermindSourceRepository

  fetch:
    url: OvermindSourceUrl
    sha256: OvermindSourceSha256
    # A GitHub tag archive wraps its tree in one `overmind-<version>`
    # directory; one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.21"

  config:
    discard

  executable overmind:
    discard

  build:
    setCurrentOwningPackageOverride("overmindSource")
    try:
      let pkg = go_package(
        binaryName = "overmind",
        mainPackage = OvermindMainPackage,
        ldflags = OvermindLdflags,
      )
      discard pkg.executable("overmind")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Every process runs in a tmux window; overmind finds tmux on PATH and
    # refuses to start without it.
    "tmux"
