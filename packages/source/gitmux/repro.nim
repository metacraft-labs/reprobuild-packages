## `gitmux` from source: the git status of the current directory, formatted
## for the tmux status bar.
##
## gitmux prints one line (branch, remote, ahead/behind, staged, conflicts,
## modified, untracked and stashed counts) that tmux shows through
## `#(gitmux "#{pane_current_path}")`. It is one command, a plain `go build`
## of the module root, and needs no cgo.
##
## ## What the version pins
##
## 0.11.5, tag `v0.11.5` (commit `5538825c…`), upstream's latest release.
## Upstream stamps the version into `main.version` when it releases
## (goreleaser's default `-X main.version={{.Version}}`, which drops the
## tag's `v`); without that, `gitmux -V` prints `<<development version>>`.
## The recipe stamps the same value, so `gitmux -V` prints `0.11.5`, as the
## release binary does, and keeps goreleaser's default `-s -w` (no symbol
## table or DWARF). The version flag is `-V`; gitmux has no `--version`.
##
## `go.mod` says `go 1.24` and `toolchain go1.24.5`. Both are minimums: Go
## older than the `toolchain` line downloads that toolchain by itself
## (`GOTOOLCHAIN=auto` in go.dev's builds), so the recipe asks for at least
## go 1.24.5 and the catalog's own Go is the one that compiles.
##
## ## The source digest
##
## The fetch pins the GitHub tag archive, as every Go recipe here does.
## Upstream publishes checksums for its release binaries, not for this
## archive, and the archive host refused the session that wrote this recipe,
## so `GitmuxSourceSha256` was computed over bytes made from the tag's git
## objects, fetched with `git`, by the command GitHub's archives are made
## with: `git archive --format=tar --prefix=gitmux-0.11.5/ v0.11.5 | gzip
## -cn` (git 2.43.0, gzip 1.12). That command gives back, byte for byte, the
## digests this catalog took from real downloads for `shfmt` 3.12.0 and
## `addlicense` 1.2.0, and its result here equals the SHA-256 that Homebrew
## (`formula/gitmux`) and the AUR (`gitmux` 0.11.5-1) record for this URL.
## The fetch checks the digest, so a different archive is refused, never
## built.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`'s docstring).
##
## ## Prior art, and what this recipe does differently
##
## Nixpkgs (`pkgs/by-name/gi/gitmux/package.nix`, 0.11.5 at the catalog's
## pinned revision and on master) builds the module root with
## `-X main.version=${version}`, without `-s -w`, skips upstream's tests
## (their testscript harness does not run on current Go) and checks
## `gitmux -V`. Spack has no gitmux package. Neither exposes a build option,
## so the recipe has none. gitmux runs `git` from `PATH`, as it does under
## Nixpkgs, so `git` is not a runtime dependency here either.
##
## Built in the cloud sandbox (V2): `repro build --tool-provisioning=path
## packages/source/gitmux`, with an engine built from the reprobuild revision
## `repro.lock` pins and go.dev's Go 1.26.10 (the catalog's pinned archive)
## on `PATH`. The archive host refused the sandbox, so the fetch read the
## archive described above from its scratch directory, and the recipe's
## sha256 check passed on it. The result is one static executable;
## `gitmux -V` printed `0.11.5`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitmuxVersion* = "0.11.5"
  GitmuxCommit* = "5538825cd1dd94eaf7924f824eeefcc897aefe9e"
    ## The commit `refs/tags/v0.11.5` names.
  GitmuxSourceUrl* =
    "https://github.com/arl/gitmux/archive/refs/tags/v0.11.5.tar.gz"
  GitmuxSourceSha256* =
    "c6a01faa5372a8c4ab24bc3a2c9665a9f430c45c79b175c1510388433637ca72"
  GitmuxLdflags* = "-s -w -X main.version=" & GitmuxVersion

package gitmuxSource:
  versions:
    "0.11.5":
      sourceRevision = "v" & GitmuxVersion
      sourceUrl = GitmuxSourceUrl
      sourceRepository = "https://github.com/arl/gitmux.git"

  fetch:
    url: "https://github.com/arl/gitmux/archive/refs/tags/v0.11.5.tar.gz"
    sha256: "c6a01faa5372a8c4ab24bc3a2c9665a9f430c45c79b175c1510388433637ca72"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod`'s `toolchain go1.24.5`: an older Go would fetch that
    # toolchain itself rather than build with the catalog's.
    "go >=1.24.5"

  config:
    discard

  executable gitmux:
    discard

  build:
    setCurrentOwningPackageOverride("gitmuxSource")
    try:
      let pkg = go_package(
        binaryName = "gitmux",
        # The main package is the module root (`gitmux.go`).
        mainPackage = ".",
        ldflags = GitmuxLdflags,
      )
      discard pkg.executable("gitmux")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
