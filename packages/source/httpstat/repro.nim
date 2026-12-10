## `httpstat` from source: see where an HTTP request's time goes.
##
## `httpstat https://example.org/` makes one request and prints the
## response's status line and headers. It then draws the time spent in each
## phase as a bar: DNS lookup, TCP connection, TLS handshake, server
## processing and content transfer. `-X`, `-H` and `-d` shape the request,
## `-L` follows redirects, `-k` skips certificate checks, and `-o`/`-O` save
## the body. A single pure-Go command with its main package at the module
## root.
##
## ## What the version pins
##
## httpstat v1.3.0 is the latest release. The interface at
## `packages/interfaces/httpstat` names the same package: this recipe is a
## realization of it, not a second package, and the only one the catalog
## has (see that header for why there is no Nix arm or release archive).
## `go.mod` declares `go 1.26.0`, which since Go 1.21 is a minimum
## toolchain. The recipe therefore asks for Go 1.26 or newer: the catalog's
## Go 1.26 archive, since the pinned nixpkgs' Go 1.25.4 cannot build it.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v1.3.0` tag (commit `a83cb1daff1b`) with
## `git archive` and `gzip -n`, the same bytes GitHub serves for the tag. No
## other packager records a digest for it to compare with. Instead, the
## unpacked tree has the `h1:` hash the Go checksum database records for
## `github.com/davecheney/httpstat@v1.3.0`.
##
## ## Prior art mirrored
##
## Upstream's Makefile `release` target stamps the version with
## `-ldflags=-X=main.version=<version>`, the version without its `v`. This
## recipe passes the same flag with cgo off, so `httpstat -v` reports
## `1.3.0` and the Go release it was built with, not `devel`. Neither nixpkgs
## nor Spack packages this program (nixpkgs' `httpstat` is reorx/httpstat,
## a different, Python program), so there are no feature options to mirror,
## and the program has none to expose.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball (fatih/color, with mattn/go-colorable,
## mattn/go-isatty and golang.org/x/sys), verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this
## directory with the host's tools (`--tool-provisioning=path`) and the
## catalog's go.dev Go 1.26.10 archive (`--tool-provisioning-for go=tarball`).
## GitHub's archive host refused the sandbox, so the fetch read the archive
## described above from its scratch directory, and the recipe's sha256 check
## passed on it. The executable is static, built with `CGO_ENABLED=0` and
## `-trimpath`. `httpstat -v` printed `1.3.0 (runtime:
## go1.26.10)`. A request to a local `python3 -m http.server` printed the
## `200 OK` response's headers and the time each phase took.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HttpstatVersion* = "1.3.0"
  HttpstatSourceSha256* =
    "8afa80059d713cbfcac74f6d431b8227bebad351aff38b799548aa2704b63667"
  HttpstatLdflags* = "-X main.version=" & HttpstatVersion
    ## Upstream's `version = "devel"` in main.go, stamped as its Makefile's
    ## `release` target does: the version without its `v`.

package httpstatSource:
  versions:
    "1.3.0":
      sourceRevision = "v" & HttpstatVersion
      sourceUrl = "https://github.com/davecheney/httpstat/archive/refs/tags/v" &
        HttpstatVersion & ".tar.gz"
      sourceRepository = "https://github.com/davecheney/httpstat.git"

  fetch:
    url: "https://github.com/davecheney/httpstat/archive/refs/tags/v1.3.0.tar.gz"
    sha256: "8afa80059d713cbfcac74f6d431b8227bebad351aff38b799548aa2704b63667"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. cgo is off, so
    # Go is the whole toolchain.
    "go >=1.26.0"

  config:
    discard

  executable httpstat:
    discard

  build:
    setCurrentOwningPackageOverride("httpstatSource")
    try:
      let pkg = go_package(
        binaryName = "httpstat",
        mainPackage = ".",
        ldflags = HttpstatLdflags,
        cgo = false)
      discard pkg.executable("httpstat")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
