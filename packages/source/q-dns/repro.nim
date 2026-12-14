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
## ## Toolchain and published advisories
##
## Built with the catalog's `go` identity, which on Linux resolves to Go
## 1.26.10. OSV lists, for that standard library, GO-2026-6859 (fixed in
## Go 1.26.11) and GO-2026-7037, GO-2026-7039, GO-2026-7049, GO-2026-7051
## and GO-2026-7052 (fixed in Go 1.26.12). The range on `go` moves to the
## first patched release once the catalog carries it.
##
## OSV (queried 2026-12-13) lists these for the module versions 0.19.12's
## `go.mod` selects:
##
## * `github.com/quic-go/quic-go` v0.59.0: GO-2026-5676 (fixed in 0.59.1).
## * `golang.org/x/net` v0.51.0: GO-2026-4918, GO-2026-5025 to GO-2026-5030,
##   GO-2026-5942, GO-2026-6603, GO-2026-6610, GO-2026-6611, GO-2026-6612,
##   GO-2026-6617, GO-2026-6860, GO-2026-6866, GO-2026-7051 and
##   GO-2026-7052 (all fixed by 0.64.0).
## * `golang.org/x/crypto` v0.48.0: GO-2026-5005, GO-2026-5006,
##   GO-2026-5013 to GO-2026-5021, GO-2026-5023, GO-2026-5033 (fixed in
##   0.52.0), GO-2026-6303 (0.55.0), GO-2026-6354 and GO-2026-6355 (0.56.0),
##   and GO-2026-5932 (the unmaintained `openpgp` package).
## * `golang.org/x/mod` v0.33.0: GO-2026-6179 and GO-2026-6180 (0.40.0).
## * `golang.org/x/sys` v0.41.0: GO-2026-5024 (0.44.0; Windows only).
## * `golang.org/x/text` v0.34.0: GO-2026-5970 (0.39.0) and GO-2026-6629
##   (0.41.0).
##
## Every one of these has a fix in a semver-compatible module release, but
## `go_package` builds the module graph the archive's own `go.sum` pins
## and has no way to override a module version, and no newer upstream
## release exists that the catalog's Go can build. They remain until one
## of those changes. Whether the affected code is reachable from this
## binary was not checked (`govulncheck` is not in the catalog).
##
## The `go` identity's macOS arms (1.23.4) and its Nix arm (1.25.4) are
## below this recipe's floor, so it does not resolve on macOS or in Nix
## provisioning mode. Its Windows x86_64 arm (1.25.11) meets the floor but
## has not been tried; its Windows aarch64 arm (1.23.4) is below the floor.
## The recipe has been built on Linux x86_64 only.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/q/q/package.nix`) builds the module root with
## `-s -w -X main.version`. This recipe also stamps the commit and a date,
## the two other values upstream's release build sets and `q --version`
## prints, so the output names the source it came from. Upstream's date is
## its build time (the 0.19.12 release binaries carry
## `2026-02-27T04:49:32Z`); this recipe stamps the commit's own time,
## `2026-02-27T04:43:52Z`, instead. Spack has no package for it. Nixpkgs
## disables the tests because they resolve real names; this recipe runs none.
##
## Status: built on Linux x86_64 on 2026-12-14 with `repro build
## packages/source/q-dns --tool-provisioning=path
## --tool-provisioning-for go=tarball`, so with the catalog's Go 1.26.10
## (the binary embeds go1.26.10). The result is a static executable, and
## `q --version` printed version 0.19.12 with commit 628e9a37 and
## 2026-02-27T04:43:52Z.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  QDnsVersion* = "0.19.12"
  QDnsCommit* = "628e9a3746161e2f47df6b6dfcc3784122f9e499"
  ## The commit's time, stamped as `main.date`. Upstream's release build
  ## stamps its build time there instead (2026-02-27T04:49:32Z for the
  ## 0.19.12 binaries); the commit's time is fixed by the source, which
  ## keeps this binary reproducible.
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
