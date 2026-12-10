## `opentofu` from source: the `tofu` infrastructure-as-code CLI, one
## static executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `tofu version` reported OpenTofu v1.12.12. The source digest
## is from bytes produced here (see "The source digest" below), not from an
## upstream checksum: upstream publishes none for its tag archives.
##
## ## What the version pins, and why not the newest release
##
## OpenTofu 1.12.12, upstream's tag archive (commit `OpentofuCommit`), the
## same release `packages/interfaces/opentofu` fetches as a binary. Its
## `go.mod` declares `go 1.26.10`, a minimum toolchain
## (https://go.dev/doc/toolchain), which is the catalog's Go. 1.12.13
## declares `go 1.26.11` and the 1.13 series `go 1.27.x`, newer than any Go
## the catalog provides; moving on waits on the catalog's Go, not on this
## recipe.
##
## ## How the version is stamped
##
## The version is in the source (`version/VERSION`, embedded at build
## time); what the build decides is whether it is a release. Upstream's
## goreleaser build (`release/.goreleaser.yaml`) is `CGO_ENABLED=0`,
## `-trimpath`, no build tags, and `-s -w -X ...version.dev=no`, without
## which `tofu version` prints `OpenTofu v1.12.12-dev`. The recipe passes
## the same flags. Upstream also sets `version.officialBuild`, and asks
## builds other than its own release process to leave it unset, so this
## recipe does: it only enables warnings meant for official binaries.
## Nixpkgs (`pkgs/by-name/op/opentofu/package.nix`) and Homebrew stamp
## `dev=no` the same way.
##
## ## Options and patches
##
## Spack has no opentofu package. Nixpkgs exposes provider plugins through
## a wrapper (`opentofu.withPlugins`), which sets `NIX_TERRAFORM_PLUGIN_DIR`
## around the binary, and patches `tofu init` to read that variable
## (`provider-path-1_12.patch`). Both serve Nix's store layout; `tofu` reads
## a plugin directory from `-plugin-dir` and its CLI configuration's
## `plugin_cache_dir` as it is, so neither is carried here. Nixpkgs builds
## `./cmd/...`; `cmd/tofu` is the one command, built alone here.
##
## ## The source digest
##
## github.com archive downloads were refused from the sandbox this recipe
## was written in, while git reads were not. `OpentofuSourceSha256` is the
## SHA-256 of the archive reproduced from the tag the way GitHub produces
## it, `git archive --format=tar.gz --prefix=opentofu-1.12.12/ v1.12.12`
## compressed with `gzip -cn`. The same method reproduces the digests
## packagers publish for 1.13.11 (Homebrew's SHA-256, Alpine's SHA-512, and
## Nixpkgs' hash of the unpacked tree) byte for byte; none publishes one
## for 1.12.12. The fetch step checks the digest, so a mismatch with the
## bytes github.com serves fails the build rather than going unnoticed.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpentofuVersion* = "1.12.12"
  OpentofuCommit* = "4e626d547ec0c2a145dc15603bb34bf94e5c6f55"
    ## The commit `refs/tags/v1.12.12` names.
  OpentofuSourceSha256* =
    "4d7ab3975e8dc4c3b351d3280fe65e9c904686bcfbb76f91cd6301761845e808"
  OpentofuLdflags* =
    "-s -w -X github.com/opentofu/opentofu/version.dev=no"

package opentofuSource:
  versions:
    "1.12.12":
      sourceRevision = "v" & OpentofuVersion
      sourceUrl =
        "https://github.com/opentofu/opentofu/archive/refs/tags/v" &
        OpentofuVersion & ".tar.gz"
      sourceRepository = "https://github.com/opentofu/opentofu.git"

  fetch:
    url: "https://github.com/opentofu/opentofu/archive/refs/tags/v1.12.12.tar.gz"
    sha256: "4d7ab3975e8dc4c3b351d3280fe65e9c904686bcfbb76f91cd6301761845e808"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.10`: a minimum, not a preference.
    "go >=1.26.10"

  config:
    discard

  executable tofu:
    discard

  build:
    setCurrentOwningPackageOverride("opentofuSource")
    try:
      let pkg = go_package(
        binaryName = "tofu",
        mainPackage = "./cmd/tofu",
        ldflags = OpentofuLdflags,
      )
      discard pkg.executable("tofu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
