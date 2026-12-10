## `q` from source: the command-line DNS client from natesales/q.
##
## The package is `q-dns` because `q` alone names nothing a reader can place;
## the executable it publishes is still `q`, the name upstream installs.
##
## ## What the version pins
##
## 0.19.12, the newest release, and the version `packages/interfaces/q-dns`
## fetches as a release binary. This is an alternative REALIZATION of one
## package, not a second package. Upstream publishes checksums for its binary
## archives only, so the source fetch pins GitHub's tag archive. Its SHA-256
## was computed over bytes produced here (the tag archived from a fresh clone,
## which reproduces GitHub's bytes) and matches the digest Homebrew's formula
## records for the same archive; Nixpkgs' hash of the unpacked tree agrees.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`, as for
## every recipe on the Go shape (see `packages/source/shfmt`). `go.mod` asks
## for Go 1.25.5, hence the range on `go`.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/q/q/package.nix`) builds the module root with
## `-s -w -X main.version`. This recipe also stamps the commit and its date,
## which upstream's release build sets and `q --version` prints, so the
## output names the source it came from. Spack has no package for it. Nixpkgs
## disables the tests because they resolve real names; this recipe runs none.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10, with a
## path-mode `repro build` of this recipe. `q --version` printed
## version 0.19.12 with its commit and date.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  QDnsVersion* = "0.19.12"
  QDnsCommit* = "628e9a3746161e2f47df6b6dfcc3784122f9e499"
  ## The commit's date, which upstream's release build stamps as the build
  ## date. A fixed value keeps the binary reproducible.
  QDnsCommitDate* = "2026-02-27T04:43:52Z"
  QDnsSourceUrl* = "https://github.com/natesales/q/archive/refs/tags/v" &
    QDnsVersion & ".tar.gz"
  QDnsSourceHash* =
    "1f56ebfb93fd380dee734cca9227149de2491c49db7b2c0f21019fd463081e4c"
  QDnsLdflags* = "-s -w -X main.version=" & QDnsVersion &
    " -X main.commit=" & QDnsCommit & " -X main.date=" & QDnsCommitDate

package qDnsSource:
  versions:
    "0.19.12":
      sourceRevision = "v" & QDnsVersion
      sourceUrl = QDnsSourceUrl
      sourceRepository = "https://github.com/natesales/q.git"

  fetch:
    url: "https://github.com/natesales/q/archive/refs/tags/v0.19.12.tar.gz"
    sha256: "1f56ebfb93fd380dee734cca9227149de2491c49db7b2c0f21019fd463081e4c"
    # A GitHub tag archive wraps its tree in one `q-0.19.12` directory, so
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.25.5"

  config:
    discard

  executable q:
    discard

  build:
    setCurrentOwningPackageOverride("qDnsSource")
    try:
      let pkg = go_package(
        binaryName = "q",
        # The module's main package is its root.
        mainPackage = ".",
        ldflags = QDnsLdflags,
      )
      discard pkg.executable("q")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
