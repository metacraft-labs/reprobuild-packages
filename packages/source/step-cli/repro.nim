## `step-cli` from source: Smallstep's `step` command.
##
## `step` handles X.509 certificates, keys, JWTs and SSH certificate
## authorities. It is one pure-Go command (`./cmd/step`) from one module, so
## the recipe has the `shfmt` shape: `go_package`, cgo off, one executable.
##
## ## What the version pins, and where the digest comes from
##
## 0.31.0, the same version `packages/interfaces/step-cli` fetches as a
## release binary: an alternative realization of one package, not a second
## package. The source is upstream's own source archive among the release
## assets (`step_0.31.0.tar.gz`), not GitHub's tag archive. Its SHA-256 is
## upstream's published one, from `checksums.txt` in the same release, and
## matches the bytes downloaded on 2026-12-10. The archive holds the tree at
## its root, with no `<repo>-<version>/` directory around it, so nothing is
## stripped.
##
## `go.mod` declares `go 1.26.0`, a minimum toolchain
## (https://go.dev/doc/toolchain), so `nativeBuildDeps` asks for Go 1.26;
## the catalog serves it from go.dev's release archive.
##
## ## The version stamp
##
## Upstream's Makefile and `.goreleaser.yml` stamp `main.Version` (the
## version without its `v`) and `main.BuildTime` (the build's wall-clock
## date) with `-X`, and build with `CGO_ENABLED=0`. The recipe stamps the
## same version, and the release commit's own date as the build time, as
## `packages/source/prysm` does: a wall-clock date would make every build a
## different binary. Nixpkgs (`pkgs/by-name/st/step-cli`) stamps only
## `main.Version` and leaves the date at upstream's `N/A`; stamping the
## commit date keeps `step version`'s "Release Date" line meaningful and
## still reproducible. `-w` (no DWARF) is upstream's and Nixpkgs' flag.
##
## Upstream's release also ships bash and zsh completion scripts beside the
## binary; this recipe publishes the command only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the source archive, verified by `go mod
## download`; see `go_package`'s docstring and `packages/source/shfmt`.
##
## Verification: built in the cloud sandbox (V2), 2026-12-10, on Linux
## x86_64 with Go 1.26.10 from the catalog's go.dev archive. The result is
## a static executable; `step version` reports
## `Smallstep CLI/0.31.0 (linux/amd64)` and `Release Date:
## 2026-09-25T19:43:47Z`, and it generated an Ed25519 key pair and a
## self-signed certificate.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  StepCliVersion* = "0.31.0"
  StepCliSourceSha256* =
    "28b8f239e4813566c68e92a7c00547dec0f3706da0c434e22a8048d012cb9246"
  StepCliReleaseDate* = "2026-09-25T19:43:47Z"
    ## The commit time of tag `v0.31.0` (8301c0dfb154), as the Go module
    ## proxy's `@latest` record reports it.

package stepCliSource:
  versions:
    "0.31.0":
      sourceRevision = "v" & StepCliVersion
      sourceUrl = "https://github.com/smallstep/cli/releases/download/v" &
        StepCliVersion & "/step_" & StepCliVersion & ".tar.gz"
      sourceRepository = "https://github.com/smallstep/cli.git"

  fetch:
    url: "https://github.com/smallstep/cli/releases/download/v0.31.0/step_0.31.0.tar.gz"
    sha256: "28b8f239e4813566c68e92a7c00547dec0f3706da0c434e22a8048d012cb9246"
    # Upstream's source archive holds `go.mod` at its root.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, as in upstream's release build, so
    # no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable step:
    discard

  build:
    setCurrentOwningPackageOverride("stepCliSource")
    try:
      let pkg = go_package(
        binaryName = "step",
        mainPackage = "./cmd/step",
        ldflags = "-w -X main.Version=" & StepCliVersion &
          " -X main.BuildTime=" & StepCliReleaseDate,
      )
      discard pkg.executable("step")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
