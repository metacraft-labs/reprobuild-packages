## `curlie` from source: curl with HTTPie's ease of use.
##
## `curlie httpbin.org/post name=value` runs `curl` with the request items
## translated into curl options (`-H`, a JSON `-d` body, `-X`) and
## pretty-prints the exchange; any curl option passes straight through. A
## single pure-Go command with its main package at the module root.
##
## ## curl at run time
##
## curlie makes no request itself: it runs `curl` (`exec.Command("curl")`,
## resolved through `PATH`) for every one. The catalog's `curl` is therefore
## this package's run-time dependency, as it is of upstream's deb and rpm
## packages (`dependencies: [curl]` in its GoReleaser configuration) and of
## Homebrew's formula. Compiling curlie needs no curl: the one among the
## recipe's build-time tools is the source fetch's, registered for every
## fetched recipe. Without a curl on `PATH`, curlie prints `exec: "curl":
## executable file not found in $PATH` and still exits 0, so a check of a
## curlie request has to read its output, not its status.
##
## ## What the version pins
##
## curlie v1.8.2, the latest release and the version the interface at
## `packages/interfaces/curlie` fetches as release archives: an alternative
## realization of one package, not a second package. (Upstream's v1.8.1 tag
## names the same commit and has no release assets.) `go.mod` declares
## `go 1.24.0`.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v1.8.2` tag (commit `56211bad5a53`) with
## `git archive` and `gzip -n`, the same bytes GitHub serves for the tag. It
## matches the digest Homebrew-core records for the same archive URL, and the
## unpacked tree has the NAR hash nixpkgs records.
##
## ## Prior art mirrored
##
## Nixpkgs (`pkgs/by-name/cu/curlie/package.nix`) builds the root package with
## `-s -w -X main.version=<version>` and no build tags, cgo setting or
## patches; it exposes no feature options, and neither does this recipe.
## Upstream's GoReleaser build passes the same flags, cgo off, and also
## stamps `main.date` with the time of its build. This recipe stamps
## `main.date` with the tag commit's time instead, so the build stays
## reproducible: `curlie version` prints `curlie 1.8.2
## (2025-03-02T17:20:11Z)` where the release binary prints its build time
## and nixpkgs' the unset `0000-00-00T00:00:00Z`. Neither nixpkgs nor
## upstream's archives carry curl; nixpkgs declares no dependency on it.
## Spack has no curlie package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball (golang.org/x/sys and x/term),
## verified by `go mod download`; see `go_package`'s docstring and
## `packages/source/shfmt`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this
## directory with the host's tools (`--tool-provisioning=path`) and the
## catalog's go.dev Go 1.25.4 archive (`--tool-provisioning-for go=tarball`).
## GitHub's archive host refused the sandbox, so the fetch read the archive
## described above from its scratch directory, and the recipe's sha256 check
## passed on it. The executable is static, built with `CGO_ENABLED=0` and
## `-trimpath`. `curlie version` printed `curlie 1.8.2
## (2025-03-02T17:20:11Z)`. A request to a local `python3 -m http.server`,
## made through the host's curl 8.5.0, printed the `200 OK` response's
## headers and body. It ran under a pseudo-terminal: like HTTPie, curlie
## sends a piped standard input as the request body, so a GET from a
## script needs a terminal on stdin.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CurlieVersion* = "1.8.2"
  CurlieSourceSha256* =
    "846ca3c5f2cca60c15eaef24949cf49607f09bdd68cbe9d81a2a026e434fa715"
  CurlieCommitTime* = "2025-03-02T17:20:11Z"
    ## The `v1.8.2` commit's time, in the format upstream's `main.date`
    ## holds; a fixed value where GoReleaser stamps the build's own time.
  CurlieLdflags* = "-s -w -X main.version=" & CurlieVersion &
    " -X main.date=" & CurlieCommitTime
    ## Upstream's `version = "v0.0.0-LOCAL"` and `date` variables in main.go,
    ## stamped as nixpkgs and GoReleaser do: the version without its `v`.

package curlieSource:
  versions:
    "1.8.2":
      sourceRevision = "v" & CurlieVersion
      sourceUrl = "https://github.com/rs/curlie/archive/refs/tags/v" &
        CurlieVersion & ".tar.gz"
      sourceRepository = "https://github.com/rs/curlie.git"

  fetch:
    url: "https://github.com/rs/curlie/archive/refs/tags/v1.8.2.tar.gz"
    sha256: "846ca3c5f2cca60c15eaef24949cf49607f09bdd68cbe9d81a2a026e434fa715"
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

  executable curlie:
    discard

  build:
    setCurrentOwningPackageOverride("curlieSource")
    try:
      let pkg = go_package(
        binaryName = "curlie",
        mainPackage = ".",
        ldflags = CurlieLdflags,
        cgo = false)
      discard pkg.executable("curlie")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Every request is made by `curl`, run from `PATH` (see the header).
    "curl"
