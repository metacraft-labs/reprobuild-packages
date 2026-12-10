## dnsproxy from source: AdGuard's DNS proxy (plain DNS, DoH, DoT, DoQ and
## DNSCrypt, upstream and downstream).
##
## ## What the version pins
##
## 0.86.0, the newest release the catalog's Go can build. 0.87.0 and later
## declare `go 1.27.x` in `go.mod`, and the catalog's `go` stops at 1.26.10;
## moving this recipe to them waits on a Go 1.27 toolchain in the catalog.
## The release-binary arms in `packages/interfaces/dnsproxy` do not wait:
## they fetch 0.87.1. Move this recipe to the newest release, and its
## `go` requirement with it, once the catalog's `go` carries 1.27.
##
## Upstream publishes no checksums. The fetch pins GitHub's tag archive. Its
## SHA-256 was computed over bytes produced here (the tag archived from a
## fresh clone, which reproduces GitHub's bytes) and matches the digest Arch
## Linux's `dnsproxy` 0.86.0-1 package records for the same archive.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`, as for
## every recipe on the Go shape (see `packages/source/shfmt`). `go.mod` asks
## for Go 1.26.8, hence the range on `go`. Its `tool` block puts upstream's
## lint tools in the module graph, so the download is larger than the
## binary's own closure; nothing of theirs is built.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/dn/dnsproxy/package.nix`, at 0.87.1) builds the
## module root with `-s -w` and skips the tests. Its version stamp names
## `internal/version`, a package this module does not have, so the stamp
## does nothing there. Upstream's own build stamps
## `github.com/AdguardTeam/golibs/version`, which is what `--version` reads,
## and this recipe follows upstream: the release, its commit and the commit
## time. Spack has no package for it.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10, with a
## path-mode `repro build` of this recipe. `dnsproxy --version`
## printed `dnsproxy version v0.86.0`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DnsproxyVersion* = "0.86.0"
  DnsproxyCommit* = "f2a42ab8563bf782c8c131b03ef2eb44569e7c9e"
  ## The commit time in Unix seconds (2026-10-01T14:23:01Z), the value
  ## upstream's build stamps. A fixed value keeps the binary reproducible.
  DnsproxyCommitTime* = "1790864581"
  DnsproxySourceUrl* =
    "https://github.com/AdguardTeam/dnsproxy/archive/refs/tags/v" &
      DnsproxyVersion & ".tar.gz"
  DnsproxySourceHash* =
    "74f7826938e4ebacb271a1adbbea00826863c62e4e2a8fe21c0c97e27f869537"
  DnsproxyVersionPackage = "github.com/AdguardTeam/golibs/version"
  DnsproxyLdflags* = "-s -w" &
    " -X " & DnsproxyVersionPackage & ".version=v" & DnsproxyVersion &
    " -X " & DnsproxyVersionPackage & ".revision=" & DnsproxyCommit &
    " -X " & DnsproxyVersionPackage & ".committime=" & DnsproxyCommitTime

package dnsproxySource:
  versions:
    "0.86.0":
      sourceRevision = "v" & DnsproxyVersion
      sourceUrl = DnsproxySourceUrl
      sourceRepository = "https://github.com/AdguardTeam/dnsproxy.git"

  fetch:
    url: "https://github.com/AdguardTeam/dnsproxy/archive/refs/tags/v0.86.0.tar.gz"
    sha256: "74f7826938e4ebacb271a1adbbea00826863c62e4e2a8fe21c0c97e27f869537"
    # A GitHub tag archive wraps its tree in one `dnsproxy-0.86.0`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.8"

  config:
    discard

  executable dnsproxy:
    discard

  build:
    setCurrentOwningPackageOverride("dnsproxySource")
    try:
      let pkg = go_package(
        binaryName = "dnsproxy",
        # The module's main package is its root; `internal/` holds only
        # libraries and upstream's tooling.
        mainPackage = ".",
        ldflags = DnsproxyLdflags,
      )
      discard pkg.executable("dnsproxy")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
