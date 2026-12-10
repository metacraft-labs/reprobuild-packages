## `air` from source: Air, live reload for Go applications.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## `repro build` with Go 1.26.10 from go.dev's release archive, then
## `air -v` (`1.67.5, built with Go 1.26.10`) and a watch run on a scratch
## module, which built and ran it, then rebuilt and re-ran it after an edit
## (Go 1.26.10 on `PATH`).
##
## ## What the version pins
##
## 1.67.5, upstream's latest stable release (2026-12-06) and the version
## `packages/interfaces/air` fetches as a release binary: this recipe is
## another realization of that package, not a second package.
##
## The source is GitHub's tag archive for v1.67.5 (tag commit
## 336cdebacbe2262c34fd7da3cbd62bb69fd640a9). Upstream publishes no checksum
## for it. The SHA-256 below was computed over bytes downloaded here: the
## tag fetched with git and archived with `git archive` and `gzip -n`, which
## reproduces GitHub's archive byte for byte (GitHub's archive endpoint did
## not answer from the machine that computed it). Homebrew's `go-air`
## formula records the same SHA-256 for the GitHub URL.
##
## ## How it builds
##
## The Go module is `github.com/air-verse/air`, with its main package at the
## module root; `go.mod` says `go 1.26.0`. cgo is off, as in upstream's
## release build, so the executable is static.
##
## `air -v` prints the two strings `main.airVersion` and `main.goVersion`
## only when BOTH are set at link time; with either one missing it falls
## back to the Go build information, which a build from a source tree
## reports as `(devel)`. Upstream's release build sets both, the second to
## the version of the Go that built it, and so does this recipe. That is why
## `go` is pinned to one version here rather than given a floor: the stamp
## names the toolchain, and the test beside this file holds the two to the
## same version.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/ai/air/package.nix` (1.67.4) builds the module
## root with ldflags `-s -w -X=main.airVersion=${version}`. This recipe
## passes those flags and adds `-X main.goVersion`, without which the
## version Nixpkgs stamps is ignored, as described above; it stamps the
## version without a leading `v`, as upstream's release build does. Nixpkgs
## also runs upstream's tests in its check phase; `go_package` has no test
## step, so they do not run here. Spack has no package for this tool. Neither exposes an override flag or a
## variant, so the recipe declares no options.
##
## Air runs its build command through `/bin/sh`, and the default one is
## `go build`, so watching a Go project needs Go. Homebrew declares `go` as a
## runtime dependency of this tool; Nixpkgs does not, and neither does this
## recipe, so a consumer that uses air on a Go project names `go` itself.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AirVersion* = "1.67.5"
  AirGoVersion* = "1.26.10"
    ## The Go this recipe builds with, and the version `air -v` names.
  AirSourceRepository* = "https://github.com/air-verse/air"
  AirSourceUrl* = AirSourceRepository & "/archive/refs/tags/v" &
    AirVersion & ".tar.gz"
  AirSourceSha256* =
    "c7d8fdd7e6c0e5f4ec0ca8dc25d7887656d4df64cef38b6b05b0ae958cfed9ba"
  AirMainPackage* = "."
  AirLdflags* = "-s -w -X main.airVersion=" & AirVersion &
    " -X main.goVersion=" & AirGoVersion
  AirNativeBuildDeps* = [
    "go ==1.26.10",
  ]

package airSource:
  versions:
    "1.67.5":
      sourceRevision = "v" & AirVersion
      sourceUrl = AirSourceUrl
      sourceRepository = AirSourceRepository

  fetch:
    url: AirSourceUrl
    sha256: AirSourceSha256
    # A GitHub tag archive wraps its tree in one `air-<version>` directory;
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. One
    # version, because `main.goVersion` names it (see the header).
    "go ==1.26.10"

  config:
    discard

  executable air:
    discard

  build:
    setCurrentOwningPackageOverride("airSource")
    try:
      let pkg = go_package(
        binaryName = "air",
        mainPackage = AirMainPackage,
        ldflags = AirLdflags,
      )
      discard pkg.executable("air")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
