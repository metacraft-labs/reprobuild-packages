## `dnslookup` from source: query a DNS server over any transport.
##
## `dnslookup example.org tls://dns.adguard-dns.com` resolves a name through
## the given upstream: plain DNS, DNS-over-HTTPS (`https://`, `h3://`),
## DNS-over-TLS (`tls://`), DNS-over-QUIC (`quic://`) or DNSCrypt (an
## `sdns://` stamp), and prints the answer with the time it took. A single
## pure-Go command with its main package at the module root.
##
## ## What the version pins
##
## dnslookup v1.12.0, the latest release and the version the interface at
## `packages/interfaces/dnslookup` fetches as release archives: an
## alternative realization of one package, not a second package. `go.mod`
## declares `go 1.26.3`, which since Go 1.21 is a minimum toolchain, so the
## recipe asks for Go 1.26.3 or newer: the catalog's Go 1.26 archive (the
## pinned nixpkgs' Go 1.25.4 cannot build it).
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v1.12.0` tag (commit `ce7d398a0a51`) with
## `git archive` and `gzip -n`, the same bytes GitHub serves for the tag. It
## matches the digest the AUR and Termux packages record for the same
## archive URL, and the unpacked tree has the NAR hash nixpkgs records for
## 1.12.0.
##
## ## Prior art mirrored
##
## Upstream's release build (its Makefile's `release` target) runs
## `CGO_ENABLED=0 go build -ldflags "-X main.VersionString=v1.12.0"`; this
## recipe passes the same flags, so `dnslookup --version` prints
## `dnslookup v1.12.0` as the release archives' binaries do. Nixpkgs
## (`pkgs/by-name/dn/dnslookup/package.nix`) builds the root package with no
## ldflags, tags or patches, so its binary reports `dnslookup master`; it
## exposes no feature options, and neither does this recipe. Spack has no
## dnslookup package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this
## directory with the host's tools (`--tool-provisioning=path`) and the
## catalog's go.dev Go 1.26.10 archive (`--tool-provisioning-for go=tarball`).
## GitHub's archive host refused the sandbox, so the fetch read the archive
## described above from its scratch directory, and the recipe's sha256 check
## passed on it. The executable is static, built with `CGO_ENABLED=0` and
## `-trimpath`. `dnslookup --version` printed `dnslookup
## v1.12.0`, and a plain-DNS query to a local responder printed the `A`
## record it answered.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DnslookupVersion* = "1.12.0"
  DnslookupSourceSha256* =
    "de4b851a21556811f26739b480fedd2c9e4fd0b238f4a4e20143e1f64b42474f"
  DnslookupLdflags* = "-X main.VersionString=v" & DnslookupVersion
    ## Upstream's `var VersionString = "master"` in main.go, stamped the way
    ## its Makefile's `release` target does (with the tag's leading `v`).

package dnslookupSource:
  versions:
    "1.12.0":
      sourceRevision = "v" & DnslookupVersion
      sourceUrl = "https://github.com/ameshkov/dnslookup/archive/refs/tags/v" &
        DnslookupVersion & ".tar.gz"
      sourceRepository = "https://github.com/ameshkov/dnslookup.git"

  fetch:
    url: "https://github.com/ameshkov/dnslookup/archive/refs/tags/v1.12.0.tar.gz"
    sha256: "de4b851a21556811f26739b480fedd2c9e4fd0b238f4a4e20143e1f64b42474f"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.3`: a minimum, not a preference. cgo is off, so
    # Go is the whole toolchain.
    "go >=1.26.3"

  config:
    discard

  executable dnslookup:
    discard

  build:
    setCurrentOwningPackageOverride("dnslookupSource")
    try:
      let pkg = go_package(
        binaryName = "dnslookup",
        mainPackage = ".",
        ldflags = DnslookupLdflags,
        cgo = false)
      discard pkg.executable("dnslookup")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
