## `tfupdate` from source: one static, cgo-free executable.
##
## tfupdate updates the version constraints of Terraform and OpenTofu, their
## providers and modules in `.tf` files, and refreshes
## `.terraform.lock.hcl`. It is the source realization of
## `packages/interfaces/tfupdate`, at the same version as that interface's
## release archive.
##
## ## What the version pins
##
## tfupdate 0.10.3, upstream's tag archive and newest release. Its `go.mod`
## declares `go 1.25.0`, a minimum toolchain
## (https://go.dev/doc/toolchain), so `nativeBuildDeps` asks for 1.25.
##
## ## The source digest
##
## `TfupdateSourceSha256` is the SHA-256 of GitHub's tag archive. Upstream
## publishes no checksum for it, and GitHub's archive host refused the sandbox
## this recipe was written in, so the digest was computed over
## `git archive --format=tar --prefix=tfupdate-0.10.3/ v0.10.3 | gzip -n` of
## the tag (commit `3a7cae3176cf2383d61b5e4e04c71d35eae9f47b`) fetched with
## git. It equals the SHA-256 homebrew-core records for this same archive
## URL, and the pipeline reproduces, byte for byte, the archive digests this
## catalog already pins for shfmt 3.12.0, addlicense 1.2.0 and libgbinder
## 1.1.56.
##
## ## How it is built
##
## `go_package` over the module root, where upstream's `main` package lives,
## with cgo off as in upstream's GoReleaser build (`CGO_ENABLED=0`). Like
## Nixpkgs (`pkgs/by-name/tf/tfupdate/package.nix`) it passes no ldflags:
## the version is a constant in `main.go`. Nixpkgs leaves cgo at Go's
## default; nothing in this module needs it.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go
## 1.26.11. `tfupdate --version` printed `0.10.3`, as upstream's release
## binary does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TfupdateVersion* = "0.10.3"
  TfupdateSourceUrl* =
    "https://github.com/minamijoyo/tfupdate/archive/refs/tags/v" &
    TfupdateVersion & ".tar.gz"
  TfupdateSourceSha256* =
    "66d0aebdbd41c82d39edb6f2b241bb194fe7a03c162a555c6baa8f8ab7c794f6"

package tfupdateSource:
  versions:
    "0.10.3":
      sourceRevision = "v" & TfupdateVersion
      sourceUrl = TfupdateSourceUrl
      sourceRepository = "https://github.com/minamijoyo/tfupdate.git"

  fetch:
    url: TfupdateSourceUrl
    sha256: TfupdateSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.25"

  config:
    discard

  executable tfupdate:
    discard

  build:
    setCurrentOwningPackageOverride("tfupdateSource")
    try:
      let pkg = go_package(
        binaryName = "tfupdate",
        mainPackage = ".",
      )
      discard pkg.executable("tfupdate")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
