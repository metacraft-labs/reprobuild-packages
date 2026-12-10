## `kind` from source: Kubernetes IN Docker, one static executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `kind version` reported v0.33.0. The source digest is published
## by packagers and was matched here (see "The source digest" below);
## upstream publishes no checksum for its tag archives.
##
## ## What the version pins
##
## kind 0.33.0, upstream's tag archive (commit `KindCommit`), the same
## release `packages/interfaces/kind` fetches as a binary. `go.mod` declares
## `go 1.17`, a language floor only: upstream builds the release with Go
## 1.26 (its `.go-version`, which its Makefile sets as `GOTOOLCHAIN`), so
## `nativeBuildDeps` asks for Go 1.26 rather than the oldest Go that
## compiles it, whose `net/http` and `crypto/tls` are out of support. The
## main package is at the module root.
##
## ## How the version is stamped
##
## The release is in the source: `pkg/cmd/kind/version` holds
## `versionCore = "0.33.0"` as a constant, so `kind version` prints
## `kind v0.33.0 ...` with no linker flag. Upstream's Makefile also passes
## `-X ...version.gitCommit` and `gitCommitCount`, which `kind version`
## prints only for a pre-release; the recipe sets the commit as upstream
## does, and leaves the count (a property of the git history, which a tag
## archive does not carry) at its empty default, which a release never
## shows. `-s -w` and `CGO_ENABLED=0` as upstream builds it.
##
## ## Options and patches
##
## Neither Nixpkgs (`pkgs/by-name/ki/kind/package.nix`) nor Spack exposes a
## build option. Nixpkgs carries `kernel-module-path.patch`, which makes
## kind mount `/run/booted-system/kernel-modules/lib/modules` into a node:
## a NixOS host layout, not one this catalog's targets have, so it is not
## applied. kind drives a container runtime (docker or podman) at run time;
## the host provides it, and this recipe declares none (Spack's
## `depends_on("podman", type="run")` is a choice this catalog leaves to the
## profile).
##
## ## The source digest
##
## `KindSourceSha256` is Homebrew's (`Formula/k/kind.rb`) for this URL;
## Alpine's `community/kind` records the matching SHA-512. github.com
## archive downloads were refused from the sandbox this recipe was written
## in, so the bytes were reproduced from the tag the way GitHub produces
## them (`git archive --prefix=kind-0.33.0/ v0.33.0 | gzip -cn`) and hash to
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
  KindVersion* = "0.33.0"
  KindCommit* = "407a9675e6d9af1200b5f57f9ca52ec6cdacce74"
    ## The commit `refs/tags/v0.33.0` names.
  KindSourceSha256* =
    "8b00b127eb567f30b028cb032d236d990404e9fd83ce7798db7f9c7a305fab34"
  KindLdflags* =
    "-s -w -X sigs.k8s.io/kind/pkg/cmd/kind/version.gitCommit=" & KindCommit

package kindSource:
  versions:
    "0.33.0":
      sourceRevision = "v" & KindVersion
      sourceUrl =
        "https://github.com/kubernetes-sigs/kind/archive/refs/tags/v" &
        KindVersion & ".tar.gz"
      sourceRepository = "https://github.com/kubernetes-sigs/kind.git"

  fetch:
    url: "https://github.com/kubernetes-sigs/kind/archive/refs/tags/v0.33.0.tar.gz"
    sha256: "8b00b127eb567f30b028cb032d236d990404e9fd83ce7798db7f9c7a305fab34"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.17`, a language floor; upstream builds 0.33.0
    # with Go 1.26 (`.go-version`), and so does this recipe.
    "go >=1.26"

  config:
    discard

  executable kind:
    discard

  build:
    setCurrentOwningPackageOverride("kindSource")
    try:
      let pkg = go_package(
        binaryName = "kind",
        # The main package is at the module root.
        mainPackage = ".",
        ldflags = KindLdflags,
      )
      discard pkg.executable("kind")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
