## `oras` from source: the OCI Registry As Storage CLI, as one static,
## cgo-free executable.
##
## ## What the version pins
##
## ORAS 1.4.0, the release `packages/interfaces/oras` fetches as a binary:
## an alternative realization of one package, not a second package. The
## source is upstream's tag archive; the Go module is `oras.land/oras` and
## the command lives at `./cmd/oras`.
##
## The digest is of the tag archive's bytes. GitHub's archive endpoint did
## not answer the sandbox this recipe was written in, so the archive was
## reproduced from the `v1.4.0` tag (commit `OrasCommit`) with
## `git archive --format=tar --prefix=oras-1.4.0/ v1.4.0 | gzip -cn`, the
## way GitHub makes it. Its SHA-256 is the one below, and it equals the
## SHA-256 Homebrew's `oras` formula records for this same URL, computed
## over the archive GitHub served (2026-12-10). Upstream publishes checksums
## for its binaries only, not for a source archive.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go 1.26.10,
## its fetch step given the reproduced archive and checking it against the
## digest below, made a static executable whose `oras version` reports
## version 1.4.0, the tag's commit and a clean tree.
##
## ## How it is built
##
## As upstream's goreleaser builds the binary it releases: `./cmd/oras`,
## `CGO_ENABLED=0`, `-trimpath`, and the same `-ldflags`, which strip the
## symbol table and DWARF, empty the build ID, and stamp the version, the
## commit and a clean tree state into `oras.land/oras/internal/version`, so
## `oras version` reports what the release binary reports. `go.mod`
## declares `go 1.26.7`, a minimum toolchain
## (https://go.dev/doc/toolchain).
##
## Prior art. Nixpkgs (`pkgs/by-name/or/oras/package.nix`, at 1.3.5) builds
## the same main package with `-s -w` and the version, an empty build
## metadata and a clean tree state, but not the commit; Spack
## (`oras/package.py`, at 0.12.0) runs upstream's `make build-linux`, whose
## link flags do stamp the commit. This recipe follows upstream's release
## flags. Neither exposes a build option, so this recipe has none; the
## shell completions Nixpkgs generates are not installed, since the Go shape
## installs executables only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OrasSourceVersion* = "1.4.0"
  OrasCommit* = "fdeb304ddeeb29f6cc9200457b8775908471c3ad"
    ## The commit `refs/tags/v1.4.0` names.
  OrasSourceUrl* =
    "https://github.com/oras-project/oras/archive/refs/tags/v1.4.0.tar.gz"
  OrasSourceSha256* =
    "453bda1279b166eb6c2bd84b5995b952403c388ad8eb2f77a9f269011f69788b"
  OrasMainPackage* = "./cmd/oras"
  OrasVersionPackage = "oras.land/oras/internal/version"
  OrasLdflags* =
    "-w -s -buildid=" &
    " -X " & OrasVersionPackage & ".Version=" & OrasSourceVersion &
    " -X " & OrasVersionPackage & ".GitCommit=" & OrasCommit &
    " -X " & OrasVersionPackage & ".BuildMetadata=" &
    " -X " & OrasVersionPackage & ".GitTreeState=clean"
    ## Upstream's goreleaser `ldflags`, with `{{.Version}}` and
    ## `{{.FullCommit}}` filled in.

package orasSource:
  versions:
    "1.4.0":
      sourceRevision = "v" & OrasSourceVersion
      sourceUrl = OrasSourceUrl
      sourceRepository = "https://github.com/oras-project/oras.git"

  fetch:
    url: "https://github.com/oras-project/oras/archive/refs/tags/v1.4.0.tar.gz"
    sha256: "453bda1279b166eb6c2bd84b5995b952403c388ad8eb2f77a9f269011f69788b"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.7`: a minimum, not a preference. `cgo` is off,
    # so no C compiler is involved.
    "go >=1.26.7"

  config:
    discard

  executable oras:
    discard

  build:
    setCurrentOwningPackageOverride("orasSource")
    try:
      let pkg = go_package(
        binaryName = "oras",
        mainPackage = OrasMainPackage,
        ldflags = OrasLdflags,
      )
      discard pkg.executable("oras")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
