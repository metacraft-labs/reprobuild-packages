## `helm` from source: the Kubernetes package manager, one static
## executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `helm version` reported v4.3.3 at the pinned commit, and `helm
## template` rendered the chart `helm create` writes. The source digest is
## from bytes produced here (see "The source digest" below), not from an
## upstream checksum: upstream publishes none for its tag archives.
##
## ## What the version pins
##
## Helm 4.3.3, upstream's tag archive (commit `HelmCommit`), the same
## release `packages/interfaces/helm` fetches as a binary. Its `go.mod`
## declares `go 1.26.0`, a minimum toolchain (https://go.dev/doc/toolchain),
## so `nativeBuildDeps` asks for Go 1.26; the catalog serves it from
## go.dev's release archive.
##
## ## How the version is stamped
##
## Upstream's Makefile builds `./cmd/helm` with `CGO_ENABLED=0`, no build
## tags, and `-w -s` plus four `-X` flags into `internal/version`: the tag,
## an empty `metadata` (it is "unreleased" only off a tag), the commit and
## the tree state. A tag archive has no git metadata, so the recipe stamps
## the pinned tag and commit itself and `clean`, as upstream's release does;
## without them `helm version` reports `v4.3` and no commit.
##
## Nixpkgs (`pkgs/applications/networking/cluster/helm/default.nix`) sets
## the same four, and also overrides the Kubernetes version the chart linter
## and `.Capabilities` default to (`k8sVersionMajor/Minor`), derived from
## the client-go it vendors. Upstream's own build does not set those, so
## neither does this recipe: the binary reports what upstream's does.
##
## ## Options
##
## Neither Nixpkgs nor Spack exposes a build-time option for helm. Nixpkgs'
## `wrapHelm { plugins = [...]; }` wraps the binary with `HELM_PLUGINS`
## after the build; plugins are separate packages, not a configuration of
## this one. Shell completions (Nixpkgs' `postInstall`) are generated at
## run time by `helm completion <shell>` and are not installed here.
##
## ## The source digest
##
## github.com archive downloads were refused from the sandbox this recipe
## was written in, while git reads were not. `HelmSourceSha256` is the
## SHA-256 of the archive reproduced from the tag the way GitHub produces
## it, `git archive --format=tar.gz --prefix=helm-4.3.3/ v4.3.3` compressed
## with `gzip -cn`. The same method reproduces the digests packagers
## publish for this repository's archives (Gentoo's for 4.2.4, Alpine's and
## Gentoo's for 3.19.0, Spack's for 4.1.4), byte for byte; none publishes
## one for 4.3.3 yet. The fetch step checks the digest, so a mismatch with
## the bytes github.com serves fails the build rather than going unnoticed.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HelmVersion* = "4.3.3"
  HelmCommit* = "cd79a8946f4c14b5c153fe988f14d0b2fe32f11c"
    ## The commit `refs/tags/v4.3.3` names.
  HelmSourceSha256* =
    "f955a81b2716ae85bd373e324893952b087bcd0cdaa08a39fde10161eb528189"
  HelmVersionPackage = "helm.sh/helm/v4/internal/version"
  HelmLdflags* =
    "-w -s" &
    " -X " & HelmVersionPackage & ".version=v" & HelmVersion &
    " -X " & HelmVersionPackage & ".metadata=" &
    " -X " & HelmVersionPackage & ".gitCommit=" & HelmCommit &
    " -X " & HelmVersionPackage & ".gitTreeState=clean"

package helmSource:
  versions:
    "4.3.3":
      sourceRevision = "v" & HelmVersion
      sourceUrl = "https://github.com/helm/helm/archive/refs/tags/v" &
        HelmVersion & ".tar.gz"
      sourceRepository = "https://github.com/helm/helm.git"

  fetch:
    url: "https://github.com/helm/helm/archive/refs/tags/v4.3.3.tar.gz"
    sha256: "f955a81b2716ae85bd373e324893952b087bcd0cdaa08a39fde10161eb528189"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. `cgo` is off,
    # so the Go toolchain is the whole build.
    "go >=1.26"

  config:
    discard

  executable helm:
    discard

  build:
    setCurrentOwningPackageOverride("helmSource")
    try:
      let pkg = go_package(
        binaryName = "helm",
        mainPackage = "./cmd/helm",
        ldflags = HelmLdflags,
      )
      discard pkg.executable("helm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
