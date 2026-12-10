## `ctop` from source: a `top`-like live view of running containers.
##
## ctop shows each container's CPU, memory, network and block I/O, read from
## the Docker daemon's socket (the default connector) or from runc's state
## (`-connector runc`); it talks to either only at run time. A single
## pure-Go command with its main package at the module root.
##
## ## What the version pins
##
## ctop v0.7.7, the latest release (2022) and the version the interface at
## `packages/interfaces/ctop` fetches as release executables. `go.mod`
## declares `go 1.15`, so the catalog's Go builds it unchanged.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v0.7.7` tag (commit `11a1cb10f416`) with
## `git archive` and `gzip -n`, the same method that reproduces the digests
## other recipes here record for GitHub tag archives. No third party records
## a digest for this archive: Homebrew-core builds ctop from the git tag
## (and pins the same commit), and nixpkgs hashes the unpacked tree.
##
## ## Prior art mirrored
##
## Upstream's Makefile builds the root package with cgo off, `-tags release`
## and `-X main.version=<version> -X main.build=<short commit>`; the
## `release` tag leaves out the `mock` connector, which exists for
## development. This recipe does the same (with nixpkgs' `-s -w`), so
## `ctop -v` reports `ctop version 0.7.7, build 11a1cb1 <go version>`, as
## upstream's own binary does. Nixpkgs (`pkgs/by-name/ct/ctop/package.nix`)
## passes no tags, so its build carries the mock connector, and stamps
## `main.build=v<version>`. runc's cgo code (`libcontainer/nsenter`,
## `seccomp/patchbpf`) is not imported by ctop or excluded by build
## constraints, so cgo off is safe. Nixpkgs exposes no feature options and
## Spack has no ctop package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Status: not built through `repro` (no V2 run yet). Outside the build
## graph, a plain `go build` of this source with this recipe's flags, cgo off
## and go.dev's Go 1.25.4 built it (2026-12-10): `ctop -v` reported `ctop
## version 0.7.7, build 11a1cb1 go1.25.4` and `ctop -h` listed only the
## docker and runc connectors.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CtopVersion* = "0.7.7"
  CtopCommit* = "11a1cb10f416b4ca5e36c22c1acc2d11dbb24fb4"
    ## The commit `refs/tags/v0.7.7` names; upstream stamps its first seven
    ## characters.
  CtopSourceSha256* =
    "0db439f2030af73ad5345884b08a33a762c3b41b30604223dd0ebddde72d2741"

package ctopSource:
  versions:
    "0.7.7":
      sourceRevision = "v" & CtopVersion
      sourceUrl = "https://github.com/bcicen/ctop/archive/refs/tags/v" &
        CtopVersion & ".tar.gz"
      sourceRepository = "https://github.com/bcicen/ctop.git"

  fetch:
    url: "https://github.com/bcicen/ctop/archive/refs/tags/v0.7.7.tar.gz"
    sha256: "0db439f2030af73ad5345884b08a33a762c3b41b30604223dd0ebddde72d2741"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. One
    # exact Go release, as `packages/source/geth` explains, so the Nix and
    # the tarball provisioning build with the same compiler.
    "go ==1.25.4"

  config:
    discard

  executable ctop:
    discard

  build:
    setCurrentOwningPackageOverride("ctopSource")
    try:
      let pkg = go_package(
        binaryName = "ctop",
        mainPackage = ".",
        ldflags = "-s -w -X main.version=" & CtopVersion &
          " -X main.build=" & CtopCommit[0 ..< 7],
        tags = @["release"],
        cgo = false)
      discard pkg.executable("ctop")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
