## `hey` from source: load-test an HTTP server.
##
## `hey -n 200 -c 50 http://localhost:8000/` sends 200 requests over 50
## concurrent workers. It then prints a summary of the response times, a
## latency histogram and distribution, the time spent in each phase (DNS,
## connect, request write, response wait and read) and the status codes
## seen. `-z 30s` runs for a duration instead of a count, and `-q` caps the
## rate per worker. A single pure-Go command with its main package at the
## module root.
##
## ## What the version pins
##
## hey v0.1.5 is the latest release. The interface at
## `packages/interfaces/hey` names the same package: this recipe is an
## alternative realization of it, not a second package. The interface pins
## no release archive, because upstream publishes none for a version.
## `go.mod` declares `go 1.24.0`. hey has no version flag: the `hey/0.0.1`
## in the User-Agent it sends is a constant in its source, not a stamp, so
## no ldflags are needed for one.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v0.1.5` tag (commit `e64ec7a3ad1e`) with
## `git archive` and `gzip -n`, the same bytes GitHub serves for the tag. It
## matches the digest Homebrew-core and MacPorts record for the same archive
## URL. The unpacked tree has the `h1:` hash the Go checksum database
## records for `github.com/rakyll/hey@v0.1.5`.
##
## ## Prior art mirrored
##
## Nixpkgs (`pkgs/by-name/he/hey/package.nix`, still at 0.1.4) builds the
## root package with no ldflags, tags or patches. It exposes no feature
## options, and neither does this recipe. Upstream's Makefile `release`
## target runs a plain `go build`, and its Dockerfile turns cgo off; this
## recipe does the same. Spack has no hey package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball (golang.org/x/net and x/text),
## verified by `go mod download`; see `go_package`'s docstring and
## `packages/source/shfmt`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this
## directory with the host's tools (`--tool-provisioning=path`) and the
## catalog's go.dev Go 1.25.4 archive (`--tool-provisioning-for go=tarball`).
## GitHub's archive host refused the sandbox, so the fetch read the archive
## described above from its scratch directory, and the recipe's sha256 check
## passed on it. The executable is static, built with `CGO_ENABLED=0` and
## `-trimpath`. `hey -n 20 -c 2` against a local `python3 -m http.server`
## reported 20 responses, all with status 200.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HeyVersion* = "0.1.5"
  HeySourceSha256* =
    "f678bc0f07c62a6513726298873940b70099aa85244efa813f6a0d925092ffe9"

package heySource:
  versions:
    "0.1.5":
      sourceRevision = "v" & HeyVersion
      sourceUrl = "https://github.com/rakyll/hey/archive/refs/tags/v" &
        HeyVersion & ".tar.gz"
      sourceRepository = "https://github.com/rakyll/hey.git"

  fetch:
    url: "https://github.com/rakyll/hey/archive/refs/tags/v0.1.5.tar.gz"
    sha256: "f678bc0f07c62a6513726298873940b70099aa85244efa813f6a0d925092ffe9"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. One
    # exact Go release, as `packages/source/geth` explains, so the Nix and
    # the tarball provisioning build with the same compiler; `go.mod` asks
    # for 1.24.0 or newer.
    "go ==1.25.4"

  config:
    discard

  executable hey:
    discard

  build:
    setCurrentOwningPackageOverride("heySource")
    try:
      let pkg = go_package(
        binaryName = "hey",
        mainPackage = ".",
        cgo = false)
      discard pkg.executable("hey")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
