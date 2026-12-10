## DNSControl from source: DNS zones as code, pushed to many providers.
##
## ## What the version pins
##
## 4.46.0, the newest release the catalog's Go can build. Every 5.x release
## declares `go 1.27` or later in `go.mod`, and the catalog's `go` stops at
## 1.26.10; moving to 5.x waits on a Go 1.27 toolchain in the catalog. No
## module in 4.46.0's closure asks for more than Go 1.26. This is the version
## `packages/interfaces/dnscontrol` fetches as a release binary.
##
## Upstream publishes checksums for its binary archives only, so the source
## fetch pins GitHub's tag archive. Its SHA-256 was computed over bytes
## produced here (the tag archived from a fresh clone, which reproduces
## GitHub's bytes). It matches the digest Homebrew's formula recorded for
## 4.46.0 and the BLAKE2b the AUR `dnscontrol` package recorded, and
## Nixpkgs' hash of the unpacked tree at 4.46.0 agrees.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`, as for
## every recipe on the Go shape (see `packages/source/shfmt`). The closure is
## large, about 310 MiB of module archives, and the build takes minutes.
## The `stringer` outputs and embedded files are committed upstream, so
## nothing is generated before the build.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/dn/dnscontrol/package.nix`, at 5.11.0) builds the
## module root with `-s` and the `pkg/version.version` stamp, and installs
## Bash and Zsh completions by running the built binary. Upstream's release
## build uses `-s -w` and the same stamp, which this recipe follows. The
## completions are not installed here: producing them means running the
## build's output inside the build. Spack has no package for it.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10, with a
## path-mode `repro build` of this recipe. `dnscontrol version`
## printed `4.46.0`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DnscontrolVersion* = "4.46.0"
  DnscontrolSourceUrl* =
    "https://github.com/DNSControl/dnscontrol/archive/refs/tags/v" &
      DnscontrolVersion & ".tar.gz"
  DnscontrolSourceHash* =
    "8267bb9285291b06efa1d1aab872acb139e93d5a8186baac3e725847c6275250"
  ## Without the stamp `dnscontrol version` runs `git describe` in the
  ## current directory, printing nothing or another repository's version.
  DnscontrolLdflags* = "-s -w" &
    " -X github.com/DNSControl/dnscontrol/v4/pkg/version.version=" &
    DnscontrolVersion

package dnscontrolSource:
  versions:
    "4.46.0":
      sourceRevision = "v" & DnscontrolVersion
      sourceUrl = DnscontrolSourceUrl
      sourceRepository = "https://github.com/DNSControl/dnscontrol.git"

  fetch:
    url: "https://github.com/DNSControl/dnscontrol/archive/refs/tags/v4.46.0.tar.gz"
    sha256: "8267bb9285291b06efa1d1aab872acb139e93d5a8186baac3e725847c6275250"
    # A GitHub tag archive wraps its tree in one `dnscontrol-4.46.0`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable dnscontrol:
    discard

  build:
    setCurrentOwningPackageOverride("dnscontrolSource")
    try:
      let pkg = go_package(
        binaryName = "dnscontrol",
        # The module's main package is its root
        # (`github.com/DNSControl/dnscontrol/v4`).
        mainPackage = ".",
        ldflags = DnscontrolLdflags,
      )
      discard pkg.executable("dnscontrol")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
