## `crane` from source: go-containerregistry's registry and image CLI, as
## one static, cgo-free executable.
##
## ## What the version pins
##
## go-containerregistry 0.22.1, the release `packages/interfaces/crane`
## fetches as a binary: an alternative realization of one package, not a
## second package. The source is the release's own source archive,
## `go-containerregistry-0.22.1.tar.gz`, which goreleaser makes from the
## tagged commit (`source: enabled: true` in upstream's `.goreleaser.yml`).
## Its tree is identical to the `v0.22.1` tag's, and unlike a GitHub tag
## archive it has no wrapper directory, so nothing is stripped.
##
## The digest is upstream's published checksum: the
## `go-containerregistry-0.22.1.tar.gz` line of the release's
## `checksums.txt`. The archive downloaded from the release matches it
## (2026-12-10).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go 1.26.10
## made a static executable whose `crane version` reports `0.22.1`.
##
## ## How it is built
##
## As upstream's goreleaser builds the `crane` it releases: the main package
## `./cmd/crane`, `CGO_ENABLED=0`, `-trimpath`, and `-s -w` with the two
## version variables set, so `crane version` prints `0.22.1` and the
## registry user agent names the same version. Nixpkgs
## (`pkgs/by-name/go/go-containerregistry/package.nix`, also 0.22.1) sets
## the same two variables but prefixes crane's with `v`; this recipe
## follows upstream's release, whose binary prints the version without it.
## Nixpkgs also builds `gcrane`; this package is `crane`, and `krane` is a
## separate Go module under `cmd/krane`. Spack has no package for it.
## Neither exposes a build option, so this recipe has none.
##
## `go.mod` declares `go 1.25.0` and `toolchain go1.26.6`. With an older
## local Go, the `toolchain` line makes the go command download that
## toolchain on its own (`GOTOOLCHAIN=auto`, https://go.dev/doc/toolchain),
## which the offline build step cannot do. Asking for at least 1.26.6 keeps
## the catalog's Go the one that builds.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`. Upstream also
## commits a `vendor/` tree; the Go shape builds with `-mod=mod` from its
## own verified module cache instead, so the vendored copies are not read.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CraneSourceVersion* = "0.22.1"
  CraneSourceUrl* =
    "https://github.com/google/go-containerregistry/releases/download/v0.22.1/go-containerregistry-0.22.1.tar.gz"
  CraneSourceSha256* =
    "aeff0c4131229c1dde5cf7e865ea74e477b4b3added333a1daaa56d97c4de07c"
  CraneMainPackage* = "./cmd/crane"
  CraneModule = "github.com/google/go-containerregistry"
  CraneLdflags* =
    "-s -w" &
    " -X " & CraneModule & "/cmd/crane/cmd.Version=" & CraneSourceVersion &
    " -X " & CraneModule & "/pkg/v1/remote/transport.Version=" &
    CraneSourceVersion
    ## Upstream's goreleaser `ldflags` for `crane`, with `{{.Version}}`
    ## (the tag without its `v`) filled in.

package craneSource:
  versions:
    "0.22.1":
      sourceRevision = "v" & CraneSourceVersion
      sourceUrl = CraneSourceUrl
      sourceRepository = "https://github.com/google/go-containerregistry.git"

  fetch:
    url: "https://github.com/google/go-containerregistry/releases/download/v0.22.1/go-containerregistry-0.22.1.tar.gz"
    sha256: "aeff0c4131229c1dde5cf7e865ea74e477b4b3added333a1daaa56d97c4de07c"
    # goreleaser's source archive has no wrapper directory: `go.mod` is at
    # its top level already.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod`'s `toolchain go1.26.6` would otherwise make an older Go
    # switch toolchains, which needs the network. `cgo` is off, so no C
    # compiler is involved.
    "go >=1.26.6"

  config:
    discard

  executable crane:
    discard

  build:
    setCurrentOwningPackageOverride("craneSource")
    try:
      let pkg = go_package(
        binaryName = "crane",
        mainPackage = CraneMainPackage,
        ldflags = CraneLdflags,
      )
      discard pkg.executable("crane")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
