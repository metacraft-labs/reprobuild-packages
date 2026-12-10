## `krew` from source: the kubectl plugin manager. One static executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `krew version` reported the tag v0.5.0 and commit 8a4a6ff.
## The source digest is published by packagers and was matched here (see
## "The source digest" below); upstream publishes no checksum for its tag
## archives.
##
## ## What the version pins
##
## krew 0.5.0, upstream's latest release, from its tag archive (commit
## `KrewCommit`): the same release `packages/interfaces/krew` fetches as
## binaries. `go.mod` declares module `sigs.k8s.io/krew` and `go 1.25`, a
## minimum toolchain (https://go.dev/doc/toolchain); the command is
## `./cmd/krew` (`./cmd/validate-krew-manifest`, an index maintainers'
## tool, is not built).
##
## The tag was moved after the release was first published: the Go module
## proxy recorded `v0.5.0` at commit `c02e7edd9c62`, and the tag now names
## `KrewCommit`, which differs from it only in
## `.github/workflows/ci.yml`. The tag archive GitHub serves, the release
## binaries and every packager follow the tag, and so does this recipe.
##
## ## How the version is stamped
##
## Upstream's release script (`hack/make-binaries.sh`) builds with
## `CGO_ENABLED=0`, the `netgo` tag and
## `-w -X sigs.k8s.io/krew/internal/version.gitCommit=<short commit>
## -X sigs.k8s.io/krew/internal/version.gitTag=v0.5.0`; Nixpkgs
## (`pkgs/by-name/kr/krew/package.nix`) stamps the same two variables with
## `-s`. A tag archive has no git metadata, so the recipe stamps the pinned
## tag and the tag commit's seven-character short form itself, with
## `-s -w`. Without the stamps `krew version` reports `unknown` for both.
## With cgo off, Go's own DNS resolver is the only one compiled in, which
## is what upstream's `netgo` tag asks for.
##
## ## Runtime dependency
##
## krew clones and updates its plugin index with the `git` command, so
## `git` is declared as a runtime dependency, as Nixpkgs puts it on the
## wrapped program's `PATH`.
##
## ## Options and prior art
##
## Nixpkgs exposes no option and applies no patch, and installs the command
## as `krew`, as this recipe does; Homebrew, Arch, Alpine and conda-forge
## install it as `kubectl-krew`, the name kubectl resolves `kubectl krew`
## to. Spack has no krew package.
##
## ## The source digest
##
## `KrewSourceSha256` is the digest conda-forge
## (`kubectl-krew-feedstock`) publishes for this archive; Alpine
## (`testing/kubectl-krew`) records the matching SHA-512. github.com
## archive downloads are refused from the sandbox this recipe was written
## in, so the bytes were reproduced from the tag the way GitHub produces
## them (`git archive --prefix=krew-0.5.0/ v0.5.0 | gzip -cn`) and hash to
## both.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KrewVersion* = "0.5.0"
  KrewCommit* = "8a4a6fffb08d2ee04b4b013253160a50ed22139c"
    ## The commit `refs/tags/v0.5.0` names (a lightweight tag).
  KrewSourceSha256* =
    "2a9a751d63f67dfc21998774ec9cccf19aa5f1a22596f43226e211578f9f6469"
  KrewVersionPackage = "sigs.k8s.io/krew/internal/version"
    ## Where upstream's `gitCommit` and `gitTag` live.
  KrewLdflags* =
    "-s -w" &
    " -X " & KrewVersionPackage & ".gitCommit=" & KrewCommit[0 ..< 7] &
    " -X " & KrewVersionPackage & ".gitTag=v" & KrewVersion

package krewSource:
  versions:
    "0.5.0":
      sourceRevision = "v" & KrewVersion
      sourceUrl = "https://github.com/kubernetes-sigs/krew/archive/refs/tags/v" &
        KrewVersion & ".tar.gz"
      sourceRepository = "https://github.com/kubernetes-sigs/krew.git"

  fetch:
    url: "https://github.com/kubernetes-sigs/krew/archive/refs/tags/v0.5.0.tar.gz"
    sha256: "2a9a751d63f67dfc21998774ec9cccf19aa5f1a22596f43226e211578f9f6469"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.25`: a minimum, not a preference. cgo is off, so
    # Go is the whole toolchain.
    "go >=1.25"

  config:
    discard

  executable krew:
    discard

  build:
    setCurrentOwningPackageOverride("krewSource")
    try:
      let pkg = go_package(
        binaryName = "krew",
        mainPackage = "./cmd/krew",
        ldflags = KrewLdflags,
        cgo = false)
      discard pkg.executable("krew")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `krew install` and `krew update` run `git` to fetch the plugin index.
    "git"
