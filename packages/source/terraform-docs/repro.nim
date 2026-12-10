## `terraform-docs` from source: one static, cgo-free executable.
##
## terraform-docs generates documentation (Markdown, AsciiDoc, JSON, YAML,
## tfvars, ...) from the inputs, outputs, providers and resources of a
## Terraform or OpenTofu module. It is the source realization of
## `packages/interfaces/terraform-docs`, at the same version as that
## interface's release archive.
##
## ## What the version pins, and why not the newest release
##
## terraform-docs 0.24.0, upstream's tag archive (commit
## `TerraformDocsCommit`). 0.25.0 and later declare `go 1.27.0` in `go.mod`,
## with `toolchain go1.27.4`, and a `go` line is a minimum toolchain
## (https://go.dev/doc/toolchain); the catalog's `go` serves 1.26.10 at
## most. Moving to 0.25 waits on the catalog's Go toolchain, not on this
## recipe.
##
## 0.24.0's `go.mod` declares `go 1.25.0` and `toolchain go1.25.8`. A Go
## older than the toolchain line would fetch go1.25.8 by itself, a compiler
## this recipe does not declare, so `nativeBuildDeps` asks for 1.25.8 or
## later.
##
## ## The source digest
##
## `TerraformDocsSourceSha256` is the SHA-256 of GitHub's tag archive. Upstream
## publishes no checksum for it, and GitHub's archive host refused the sandbox
## this recipe was written in, so the digest was computed over
## `git archive --format=tar --prefix=terraform-docs-0.24.0/ v0.24.0 | gzip -n`
## of the tag fetched with git. That pipeline reproduces, byte for byte, the
## archive digests this catalog already pins for shfmt 3.12.0, addlicense
## 1.2.0 and libgbinder 1.1.56, and the one homebrew-core records for this
## repository's v0.25.1 archive. The value was not read from bytes GitHub
## served, so the fetch edge's check on the first build is the first time it
## meets them.
##
## ## How it is built
##
## `go_package` over the module root, where upstream's `main` package lives,
## with cgo off as in upstream's GoReleaser build (`CGO_ENABLED=0`).
## Nixpkgs (`pkgs/by-name/te/terraform-docs/package.nix`) builds the same
## command with cgo off and `-s -w`; its other main package, `scripts`, is
## excluded there and not built here. `TerraformDocsLdflags` passes the same
## `-s -w` plus upstream's GoReleaser commit stamp, so `--version` prints
## `terraform-docs version v0.24.0 9d44551 <os>/<arch>`, as upstream's
## release binary does; the version itself is a constant in
## `internal/version`. Nixpkgs also writes Bash, Fish and Zsh completions by
## running the built binary; `go_package` has no install step to do that,
## so this recipe installs the executable only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go
## 1.26.11. `terraform-docs --version` printed
## `terraform-docs version v0.24.0 9d44551 linux/amd64`, as upstream's
## release binary does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TerraformDocsVersion* = "0.24.0"
  TerraformDocsCommit* = "9d4455198941806aa02ec14369de030cda2c2b59"
    ## The commit `v0.24.0` names; `TerraformDocsLdflags` stamps its short
    ## form, as upstream's GoReleaser `{{ .ShortCommit }}` does.
  TerraformDocsSourceUrl* =
    "https://github.com/terraform-docs/terraform-docs/archive/refs/tags/v" &
    TerraformDocsVersion & ".tar.gz"
  TerraformDocsSourceSha256* =
    "e3c971a1f2a02732d964e19e65c901b4e02cca62c4b748c05d22e9690d055540"
  TerraformDocsLdflags* =
    "-s -w -X github.com/terraform-docs/terraform-docs/internal/version.commit=" &
    TerraformDocsCommit[0 ..< 7]

package terraformDocsSource:
  versions:
    "0.24.0":
      sourceRevision = "v" & TerraformDocsVersion
      sourceUrl = TerraformDocsSourceUrl
      sourceRepository = "https://github.com/terraform-docs/terraform-docs.git"

  fetch:
    url: TerraformDocsSourceUrl
    sha256: TerraformDocsSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. 1.25.8
    # is `go.mod`'s toolchain line (see the header).
    "go >=1.25.8"

  config:
    discard

  # Backticks because the name carries a hyphen.
  executable `terraform-docs`:
    discard

  build:
    setCurrentOwningPackageOverride("terraformDocsSource")
    try:
      let pkg = go_package(
        binaryName = "terraform-docs",
        mainPackage = ".",
        ldflags = TerraformDocsLdflags,
      )
      discard pkg.executable("terraform-docs")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
