## `gofumpt` from source: the stricter Go formatter, one static executable.
##
## gofumpt built as a single pure-Go executable with cgo off, as upstream's
## release binaries are, so it links no C library and runs unchanged from
## its store prefix on any x86-64 Linux.
##
## ## What the version pins
##
## Release 0.12.0, commit `3e07e7e70ac93761d8e79ca0083a19e3d59f753d`,
## upstream's tag archive. The module is `mvdan.cc/gofumpt` and its main
## package is the module root. `go.mod` declares `go 1.26.0`, a minimum
## toolchain, so the recipe asks the catalog's `go` for 1.26 or newer.
##
## ## The version stamp
##
## `internal/version` reports the module version from the build information
## unless `main.version` is set, and a tarball build has none: it would
## print `(devel) (go<x>)`. The recipe sets `-X main.version=v0.12.0`, with
## `-s`, exactly as nixpkgs does, so `gofumpt -version` prints
## `v0.12.0 (go<x>)`.
##
## ## Digest
##
## The GitHub tag archive answered 403 from the cloud sandbox this recipe
## was written in, so its SHA-256 was not taken from downloaded bytes. It is
## the digest Homebrew publishes for this URL (`Formula/g/gofumpt.rb`), and
## it equals a reproduction with
## `git archive --format=tar --prefix=gofumpt-0.12.0/ v0.12.0 | gzip -n`.
## Upstream publishes no source checksum.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/go/gofumpt/package.nix`): `CGO_ENABLED = "0"`,
## `-s -X main.version=v<version>`, the default sub-packages (the root), no
## options; its check skips one test that needs the network. This recipe
## builds the same. Spack has no package for it.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this directory
## with the host's tools (`--tool-provisioning=path`) and the catalog's go.dev
## Go 1.26.10 archive (`--tool-provisioning-for go=tarball`). The executable is
## static, built with `CGO_ENABLED=0` and `-trimpath`; `gofumpt -version`
## printed `v0.12.0 (go1.26.10)`, and `gofumpt -l` listed a mis-formatted sample
## file.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GofumptVersion* = "0.12.0"
  GofumptCommit* = "3e07e7e70ac93761d8e79ca0083a19e3d59f753d"
  GofumptSourceSha256* =
    "b6d5d14692cad23996da4329bf24d30324af30125dd5261e6d9b0c5bc8b20b28"
  GofumptLdflags* = "-s -X main.version=v" & GofumptVersion

package gofumptSource:
  versions:
    "0.12.0":
      sourceRevision = "v" & GofumptVersion
      sourceUrl = "https://github.com/mvdan/gofumpt/archive/refs/tags/v" &
        GofumptVersion & ".tar.gz"
      sourceRepository = "https://github.com/mvdan/gofumpt.git"

  fetch:
    url: "https://github.com/mvdan/gofumpt/archive/refs/tags/v0.12.0.tar.gz"
    sha256: "b6d5d14692cad23996da4329bf24d30324af30125dd5261e6d9b0c5bc8b20b28"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum toolchain, not a preference. The
    # whole toolchain this package needs: cgo is off.
    "go >=1.26"

  config:
    discard

  executable gofumpt:
    discard

  build:
    setCurrentOwningPackageOverride("gofumptSource")
    try:
      let pkg = go_package(
        binaryName = "gofumpt",
        # The main package is the module root.
        mainPackage = ".",
        ldflags = GofumptLdflags,
        cgo = false)
      discard pkg.executable("gofumpt")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
