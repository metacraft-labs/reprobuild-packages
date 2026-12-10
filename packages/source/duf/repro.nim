## `duf` from source: disk usage and free space, a friendlier `df`.
##
## duf lists mounted file systems grouped by kind, with used and free space
## as bars, and `duf --json` prints the same table for scripts. A single
## pure-Go command with its main package at the module root.
##
## ## What the version pins
##
## duf v0.9.1, the latest release and the version the interface at
## `packages/interfaces/duf` fetches as release archives. `go.mod` declares
## `go 1.23.0`, so the catalog's Go builds it unchanged.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v0.9.1` tag with `git archive` and
## `gzip -n` (the same bytes GitHub serves for the tag), and it matches the
## digest Homebrew-core records for the same archive URL.
##
## ## Prior art mirrored
##
## Upstream's GoReleaser configuration and nixpkgs
## (`pkgs/by-name/du/duf/package.nix`) both build the root package with cgo
## off and `-s -w -X main.Version=<version>`; upstream also stamps
## `main.CommitSHA`, which nixpkgs leaves empty, and so does this recipe.
## With the stamp and no git metadata, `duf --version` prints `duf 0.9.1`.
## Neither sets build tags or patches, and nixpkgs exposes no feature
## options; neither does this recipe. Nixpkgs also installs the committed
## `duf.1` man page; this recipe publishes the command only. Spack has no duf
## package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Status: not built through `repro` (no V2 run yet). Outside the build
## graph, a plain `go build` of this source with this recipe's flags, cgo off
## and go.dev's Go 1.25.4 built it (2026-12-10): `duf --version` reported
## `duf 0.9.1` and `duf --json /` listed the mounts.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DufVersion* = "0.9.1"
  DufSourceSha256* =
    "1334d8c1a7957d0aceebe651e3af9e1c1e0c6f298f1feb39643dd0bd8ad1e955"

package dufSource:
  versions:
    "0.9.1":
      sourceRevision = "v" & DufVersion
      sourceUrl = "https://github.com/muesli/duf/archive/refs/tags/v" &
        DufVersion & ".tar.gz"
      sourceRepository = "https://github.com/muesli/duf.git"

  fetch:
    url: "https://github.com/muesli/duf/archive/refs/tags/v0.9.1.tar.gz"
    sha256: "1334d8c1a7957d0aceebe651e3af9e1c1e0c6f298f1feb39643dd0bd8ad1e955"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. One
    # exact Go release, as `packages/source/geth` explains, so the Nix and
    # the tarball provisioning build with the same compiler.
    "go ==1.25.4"

  config:
    discard

  executable duf:
    discard

  build:
    setCurrentOwningPackageOverride("dufSource")
    try:
      let pkg = go_package(
        binaryName = "duf",
        mainPackage = ".",
        # Upstream's GoReleaser flags, less the commit, which a tag archive
        # does not carry.
        ldflags = "-s -w -X main.Version=" & DufVersion,
        cgo = false)
      discard pkg.executable("duf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
