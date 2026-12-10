## `umoci` from source: the OCI image manipulation tool, as one static,
## cgo-free executable.
##
## ## What the version pins
##
## umoci 0.6.0, the release `packages/interfaces/umoci` fetches as a binary:
## an alternative realization of one package, not a second package. The
## source is upstream's own release tarball, `umoci.tar.xz`, which upstream's
## `hack/release.sh` makes with `git archive --prefix=umoci-0.6.0/` from the
## tagged commit; its tree is identical to the `v0.6.0` tag's.
##
## The digest is upstream's published checksum: the `umoci.tar.xz` line of
## the release's `umoci.sha256sum`, which is clear-signed by the maintainer
## key in the repository's `umoci.keyring` (the signature verified). The
## tarball downloaded from the release matches it (2026-12-10).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go 1.26.10
## made a static executable whose `umoci --version` reports `umoci version
## 0.6.0`.
##
## ## How it is built
##
## As upstream builds its release binaries (`make umoci.static`, which
## `hack/release.sh` runs with an empty commit): `CGO_ENABLED=0`, no build
## tags, and `-ldflags "-s -w"`. The version needs no stamping: umoci embeds
## its `VERSION` file (`//go:embed`), so `umoci --version` prints
## `umoci version 0.6.0` from the tarball alone. `go.mod` declares
## `go 1.24.0`, a minimum toolchain (https://go.dev/doc/toolchain).
##
## Prior art. Nixpkgs (`pkgs/by-name/um/umoci/package.nix`, also 0.6.0)
## builds the same main package with `buildGoModule`, `-s -w` and
## `-X main.version=...`; the last is a no-op since umoci moved its version
## into the embedded file, so it is not mirrored. Nixpkgs also renders the
## man pages with `go-md2man`. Spack (`umoci/package.py`, at 0.4.7) runs
## upstream's Makefile under a GOPATH layout. Neither exposes a build
## option (no Spack variants, no Nixpkgs override flags), so this recipe has
## none. The man pages are not built: the Go shape installs executables
## only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`. Upstream also
## commits a `vendor/` tree; the Go shape builds with `-mod=mod` from its
## own verified module cache instead, so the vendored copies are not read.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  UmociSourceVersion* = "0.6.0"
  UmociSourceUrl* =
    "https://github.com/opencontainers/umoci/releases/download/v0.6.0/umoci.tar.xz"
  UmociSourceSha256* =
    "8fca9947afe42c86468be9eb87e74269cb7ae2c292c2008212bd197c4c88aeec"
  UmociMainPackage* = "./cmd/umoci"
  UmociLdflags* = "-s -w"
    ## Upstream's release link flags. Its Makefile also passes
    ## `-X github.com/opencontainers/umoci.gitCommit=$(COMMIT)`, but the
    ## release script empties the commit, so the release binary carries none.

package umociSource:
  versions:
    "0.6.0":
      sourceRevision = "v" & UmociSourceVersion
      sourceUrl = UmociSourceUrl
      sourceRepository = "https://github.com/opencontainers/umoci.git"

  fetch:
    url: "https://github.com/opencontainers/umoci/releases/download/v0.6.0/umoci.tar.xz"
    sha256: "8fca9947afe42c86468be9eb87e74269cb7ae2c292c2008212bd197c4c88aeec"
    # `git archive --prefix=umoci-0.6.0/` wraps the tree in one directory, so
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.24.0`: a minimum, not a preference. `cgo` is off,
    # so no C compiler is involved.
    "go >=1.24"

  config:
    discard

  executable umoci:
    discard

  build:
    setCurrentOwningPackageOverride("umociSource")
    try:
      let pkg = go_package(
        binaryName = "umoci",
        mainPackage = UmociMainPackage,
        ldflags = UmociLdflags,
      )
      discard pkg.executable("umoci")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
