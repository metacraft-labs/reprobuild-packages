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
## ## Toolchain and published advisories
##
## Built with the catalog's `go` identity, which on Linux resolves to Go
## 1.26.10. OSV lists, for that standard library, GO-2026-6859 (fixed in
## Go 1.26.11) and GO-2026-7037, GO-2026-7039, GO-2026-7049, GO-2026-7051
## and GO-2026-7052 (fixed in Go 1.26.12). The range on `go` moves to the
## first patched release once the catalog carries it.
##
## OSV (queried 2026-12-13) lists these for the module versions 4.46.0's
## `go.mod` selects:
##
## * `golang.org/x/net` v0.57.0: GO-2026-6603, GO-2026-6610, GO-2026-6611,
##   GO-2026-6612, GO-2026-6617 (fixed in 0.60.0), GO-2026-6860,
##   GO-2026-6866 (0.62.0), GO-2026-7051 and GO-2026-7052 (0.64.0).
## * `golang.org/x/crypto` v0.54.0: GO-2026-6303 (0.55.0), GO-2026-6354
##   and GO-2026-6355 (0.56.0), and GO-2026-5932 (the unmaintained `openpgp`
##   package).
## * `google.golang.org/grpc` v1.83.0: GO-2026-6348, GO-2026-6441 (fixed in
##   1.83.1) and GO-2026-6443 (1.83.2).
## * `go.opentelemetry.io/otel` and `otel/trace` v1.44.0: GO-2026-6975 and
##   GO-2026-6974 (1.47.0).
## * `golang.org/x/mod` v0.38.0: GO-2026-6179 and GO-2026-6180 (0.40.0).
## * `golang.org/x/text` v0.40.0: GO-2026-6629 (0.41.0).
##
## Every one of these has a fix in a semver-compatible module release, but
## `go_package` builds the module graph the archive's own `go.sum` pins
## and has no way to override a module version, and no newer upstream
## release exists that the catalog's Go can build. They remain until one
## of those changes. Whether the affected code is reachable from this
## binary was not checked (`govulncheck` is not in the catalog).
##
## The `go` identity's macOS arms (1.23.4), its Windows arms (1.25.11 on
## x86_64, 1.23.4 on aarch64) and its Nix arm (1.25.4) are below this
## recipe's floor, so it resolves on Linux in tarball or path mode only,
## and it has been built on Linux x86_64 only.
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
## Status: built on Linux x86_64 on 2026-12-14 with `repro build
## packages/source/dnscontrol --tool-provisioning=path
## --tool-provisioning-for go=tarball`, so with the catalog's Go 1.26.10
## (the binary embeds go1.26.10). The result is a static executable, and
## `dnscontrol version` printed `4.46.0`.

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
