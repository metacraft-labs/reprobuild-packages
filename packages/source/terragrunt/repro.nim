## `terragrunt` from source: one static, cgo-free executable.
##
## Terragrunt orchestrates Terraform and OpenTofu: it runs many modules as
## one stack, keeps their backend and provider configuration DRY and wires
## one module's outputs into another's inputs. It runs `terraform` or `tofu`
## from `PATH` and declares neither, as upstream does. It is the source
## realization of `packages/interfaces/terragrunt`, at the same version as
## that interface's release binary.
##
## ## What the version pins, and why not the newest release
##
## Terragrunt 1.1.3, upstream's tag archive (commit `TerragruntCommit`).
## 1.1.4 and every later release declare `go 1.27` or newer in `go.mod`, and
## a `go` line is a minimum toolchain (https://go.dev/doc/toolchain); the
## catalog's `go` serves 1.26.10 at most. 1.1.3 declares `go 1.26`, so
## `nativeBuildDeps` asks for that. Moving to 1.2 waits on the catalog's Go
## toolchain, not on this recipe.
##
## ## The source digest
##
## `TerragruntSourceSha256` is the SHA-256 of GitHub's tag archive. Upstream
## publishes no checksum for it, and GitHub's archive host refused the sandbox
## this recipe was written in, so the digest was computed over
## `git archive --format=tar --prefix=terragrunt-1.1.3/ v1.1.3 | gzip -n` of
## the tag fetched with git. That pipeline reproduces, byte for byte, the
## archive digests this catalog already pins for shfmt 3.12.0, addlicense
## 1.2.0 and libgbinder 1.1.56, and the one homebrew-core records for this
## repository's v1.2.4 archive. The value was not read from bytes GitHub
## served, so the fetch edge's check on the first build is the first time it
## meets them.
##
## ## How it is built
##
## `go_package` over the module root, where upstream's `main` package lives,
## with cgo off and `TerragruntLdflags`, the flags of upstream's own
## Makefile `build` target: `-s -w` and the tag stamped into
## `internal/version.Version`, without which `--version` prints `latest`.
## Nixpkgs (`pkgs/by-name/te/terragrunt/package.nix`) stamps the same
## variable but builds with cgo on and links with `-extldflags '-static'`;
## with cgo off, as upstream builds, Go's own linker already produces a
## static executable, so there is nothing for those flags to apply to.
## Nixpkgs also runs `make generate-mocks` (mockgen) first. At 1.1.3 the
## generated mocks are committed (`internal/tf/getproviders/mocks`) and only
## tests import them, so the command needs no mockgen. Nixpkgs excludes
## `test/flake` from its build; this recipe builds the root package only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go
## 1.26.11. `terragrunt --version` printed `terragrunt version v1.1.3`, as
## upstream's release binary does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TerragruntVersion* = "1.1.3"
  TerragruntCommit* = "54c43a44c62c3171c0279951cf44877af1a2ecb3"
    ## The commit `v1.1.3` names.
  TerragruntSourceUrl* =
    "https://github.com/gruntwork-io/terragrunt/archive/refs/tags/v" &
    TerragruntVersion & ".tar.gz"
  TerragruntSourceSha256* =
    "1c3cf49a69de95dc7d7214ec2545be15522ca9a2e76dee0200da85f2e87a7848"
  TerragruntLdflags* =
    "-s -w -X github.com/gruntwork-io/terragrunt/internal/version.Version=v" &
    TerragruntVersion

package terragruntSource:
  versions:
    "1.1.3":
      sourceRevision = "v" & TerragruntVersion
      sourceUrl = TerragruntSourceUrl
      sourceRepository = "https://github.com/gruntwork-io/terragrunt.git"

  fetch:
    url: TerragruntSourceUrl
    sha256: TerragruntSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable terragrunt:
    discard

  build:
    setCurrentOwningPackageOverride("terragruntSource")
    try:
      let pkg = go_package(
        binaryName = "terragrunt",
        mainPackage = ".",
        ldflags = TerragruntLdflags,
      )
      discard pkg.executable("terragrunt")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
