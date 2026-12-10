## `tflint` from source: one static, cgo-free executable.
##
## TFLint is the pluggable linter for Terraform and OpenTofu configurations.
## The Terraform language ruleset is bundled in the executable; the provider
## rulesets (AWS, Google, Azure) are separate plugins and are not part of
## this package. It is the source realization of `packages/interfaces/tflint`,
## at the same version as that interface's release archive.
##
## ## Licence
##
## Most of the tree is MPL-2.0, but some files of its `terraform` package are
## derived from Terraform 1.6 or later and are under BUSL-1.1
## (`LICENSE-BUSL`, licensor IBM). Upstream states that the executable is
## therefore bound by both licenses.
##
## ## What the version pins
##
## TFLint 0.66.0, upstream's tag archive and newest release. Its `go.mod`
## declares `go 1.26.10`, a minimum toolchain
## (https://go.dev/doc/toolchain), so `nativeBuildDeps` asks for that; the
## catalog serves it from go.dev's release archive.
##
## ## The source digest
##
## `TflintSourceSha256` is the SHA-256 of GitHub's tag archive. Upstream
## publishes no checksum for it, and GitHub's archive host refused the sandbox
## this recipe was written in, so the digest was computed over
## `git archive --format=tar --prefix=tflint-0.66.0/ v0.66.0 | gzip -n` of
## the tag (commit `682cb3563394ecef93f0974fc19588ba3a1afcdb`) fetched with
## git. That pipeline reproduces, byte for byte, the archive digests this
## catalog already pins for shfmt 3.12.0, addlicense 1.2.0 and libgbinder
## 1.1.56, and those homebrew-core records for terraform-docs, terragrunt,
## tfupdate and hcledit. homebrew-core does not carry tflint, so no third
## party's record of this archive was compared. The value was not read from
## bytes GitHub served, so the fetch edge's check on the first build is the
## first time it meets them.
##
## ## How it is built
##
## `go_package` over the module root, where upstream's `main` package lives
## (Nixpkgs' `subPackages = [ "." ]`, `pkgs/by-name/tf/tflint/package.nix`),
## with cgo off as both upstream's GoReleaser build and Nixpkgs set it.
## `TflintLdflags` is Nixpkgs' `-s -w`. The version is a constant in
## `tflint/meta.go`, so nothing is stamped. Nixpkgs' `tflint.withPlugins`
## wraps the executable with a `TFLINT_PLUGIN_DIR` of plugin packages; the
## plugins are not in this catalog, so there is no such wrapper here.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go
## 1.26.11. `tflint --version` printed `TFLint version 0.66.0` and
## `+ ruleset.terraform (0.17.0-bundled)`, as upstream's release binary
## does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TflintVersion* = "0.66.0"
  TflintSourceUrl* =
    "https://github.com/terraform-linters/tflint/archive/refs/tags/v" &
    TflintVersion & ".tar.gz"
  TflintSourceSha256* =
    "e67efd787f18bbcec641a9799f983bf1965a891fc77dc8cec5b9a24681daa7b6"
  TflintLdflags* = "-s -w"

package tflintSource:
  versions:
    "0.66.0":
      sourceRevision = "v" & TflintVersion
      sourceUrl = TflintSourceUrl
      sourceRepository = "https://github.com/terraform-linters/tflint.git"

  fetch:
    url: TflintSourceUrl
    sha256: TflintSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.10"

  config:
    discard

  executable tflint:
    discard

  build:
    setCurrentOwningPackageOverride("tflintSource")
    try:
      let pkg = go_package(
        binaryName = "tflint",
        mainPackage = ".",
        ldflags = TflintLdflags,
      )
      discard pkg.executable("tflint")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
