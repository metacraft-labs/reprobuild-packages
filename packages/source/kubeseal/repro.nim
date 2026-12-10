## `kubeseal` from source: the Sealed Secrets client, which encrypts a
## Kubernetes Secret for one cluster's controller. One static executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `kubeseal --version` reported 0.40.0, and a Secret sealed
## with a local certificate was recovered with its private key
## (`--recovery-unseal`). The source digest was computed here over bytes
## reproduced from the tag, which packagers' own digests match (see "The
## source digest" below); upstream publishes no checksum for its tag
## archives.
##
## ## What the version pins, and why not the newest release
##
## kubeseal 0.40.0, from the `bitnami-labs/sealed-secrets` tag archive
## (commit `KubesealCommit`): the same release `packages/interfaces/kubeseal`
## fetches as binaries. 0.41.0 and later declare `go 1.27.3` in `go.mod`,
## newer than any Go the catalog provides; 0.40.0 declares `go 1.26.8`, a
## minimum toolchain (https://go.dev/doc/toolchain) the catalog's Go 1.26
## satisfies. Moving to 0.41 waits on the catalog's Go, not on this recipe.
## The Go module is `github.com/bitnami/sealed-secrets` (the repository's
## old owner), and the client is its `./cmd/kubeseal`; the controller,
## `./cmd/controller`, is not built.
##
## ## How the version is stamped
##
## Upstream's GoReleaser build is `CGO_ENABLED=0` with
## `-X main.VERSION=0.40.0`; Nixpkgs (`pkgs/by-name/ku/kubeseal/package.nix`)
## adds `-s -w`, and this recipe passes the same
## `-s -w -X main.VERSION=0.40.0`. Without the flag, a build from a tag
## archive (no VCS metadata, so the module version reads `(devel)`) prints
## `kubeseal version: UNKNOWN`; with it, `kubeseal --version` prints
## `kubeseal version: 0.40.0`, as the release binaries do.
##
## ## Options and prior art
##
## Nixpkgs builds only `cmd/kubeseal`, with no option, patch, build tag or
## completion files; Homebrew builds it through upstream's Makefile with the
## same stamp. Spack has no Sealed Secrets package.
##
## ## The source digest
##
## github.com archive downloads are refused from the sandbox this recipe
## was written in, so the bytes were reproduced from the tag the way GitHub
## produces them (`git archive --prefix=sealed-secrets-0.40.0/ v0.40.0 |
## gzip -cn`). Their SHA-512 is the one Alpine (`testing/kubeseal`)
## records for this archive, and the unpacked tree has the NAR hash of
## Nixpkgs' `src` for 0.40.0; no packager publishes a SHA-256 of it, so
## `KubesealSourceSha256` is computed over those bytes.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KubesealVersion* = "0.40.0"
  KubesealCommit* = "7117727b801514f4c6e3b2cd23cdb74b81f57a86"
    ## The commit `refs/tags/v0.40.0` names (a lightweight tag).
  KubesealSourceSha256* =
    "d80d44401f3516d2b31c3e51dcd0826ad8ae90d976c2e86010be2c665ff23d99"
  KubesealLdflags* = "-s -w -X main.VERSION=" & KubesealVersion

package kubesealSource:
  versions:
    "0.40.0":
      sourceRevision = "v" & KubesealVersion
      sourceUrl =
        "https://github.com/bitnami-labs/sealed-secrets/archive/refs/tags/v" &
        KubesealVersion & ".tar.gz"
      sourceRepository = "https://github.com/bitnami-labs/sealed-secrets.git"

  fetch:
    url: "https://github.com/bitnami-labs/sealed-secrets/archive/refs/tags/v0.40.0.tar.gz"
    sha256: "d80d44401f3516d2b31c3e51dcd0826ad8ae90d976c2e86010be2c665ff23d99"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.8`: a minimum, not a preference. cgo is off,
    # so Go is the whole toolchain.
    "go >=1.26.8"

  config:
    discard

  executable kubeseal:
    discard

  build:
    setCurrentOwningPackageOverride("kubesealSource")
    try:
      let pkg = go_package(
        binaryName = "kubeseal",
        mainPackage = "./cmd/kubeseal",
        ldflags = KubesealLdflags,
        cgo = false)
      discard pkg.executable("kubeseal")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
