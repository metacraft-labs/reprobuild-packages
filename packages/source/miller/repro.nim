## `miller` from source: Miller's `mlr`, built from upstream's release
## tarball as one pure-Go, statically linked executable.
##
## ## What the version pins
##
## 6.24.0, the version `packages/interfaces/miller` fetches as release
## archives: an alternative realization of one package, not a second
## package. The package is `miller`; the command is `mlr`.
##
## The source is upstream's own release tarball, `miller-6.24.0.tar.gz`, which
## upstream's `tools/release.sh` attaches to the release beside a `.sha256`
## file. The SHA-256 below is the one that file publishes, and it matches the
## bytes downloaded on 2026-12-10 (Homebrew's formula and Debian's
## `miller_6.24.0-1.dsc` pin the same tarball at the same digest). It holds
## the whole module (`go.mod`, `go.sum`, `cmd/`, `pkg/`, `man/`) under one
## `miller-6.24.0/` directory; it leaves out the documentation site and other
## trees the build never reads, and nothing in it differs from the tag
## `v6.24.0` (commit 6e40cced4ed0).
##
## `go.mod` says `go 1.26.10`, a minimum toolchain since Go 1.21, which is
## what `nativeBuildDeps` asks for. The version is a constant in
## `pkg/version/version.go`, so the build stamps nothing: `mlr --version`
## prints `mlr 6.24.0`.
##
## ## How it is built, and from what prior art
##
## nixpkgs (`pkgs/by-name/mi/miller/package.nix`, at nixpkgs master
## c74babbe8f52, version 6.22.0) builds `subPackages = [ "cmd/mlr" ]` with
## `buildGoModule`, no ldflags and no tags, and exposes no override options.
## Upstream's release build (`.goreleaser.yml`) is `./cmd/mlr` with cgo off,
## `-trimpath` and goreleaser's default ldflags: `-s -w`, and `-X main.*`
## stamps that name variables miller does not declare. This recipe builds
## the same command the same way: cgo off and `-trimpath` are what
## `go_package` always does, and `-s -w` is passed below so the executable
## is stripped as upstream's is. Spack has no miller package.
##
## Not built here: the man page (`man/mlr.1`, prebuilt in the tarball) and the
## bash and zsh completions nixpkgs generates by running `mlr completion`.
## `go_package` installs executables only.
##
## ## Build status
##
## Built in the cloud sandbox (V2) on 2026-12-10: a path-mode `repro build`
## of this directory with Go 1.27.4 downloaded the release tarball and
## produced a static, stripped `mlr`, which reports `mlr 6.24.0` and turns
## a CSV file into JSON and back byte for byte. The contract test beside
## this file checks the pins, the toolchain floor and the flags.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`. The Go module proxy
## does not serve miller 6.24.0 itself (it rejects some file names under
## `test/input/`), which does not matter here: the module is the fetched
## tarball, and only its dependencies come through the proxy.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MillerVersion* = "6.24.0"
  MillerCommit* = "6e40cced4ed031affce5cdd6c43365deb6510cc6"
    ## The commit the `v6.24.0` tag names; the tarball carries no git
    ## metadata, so this is recorded for review only.
  MillerSourceUrl* =
    "https://github.com/johnkerl/miller/releases/download/v" &
    MillerVersion & "/miller-" & MillerVersion & ".tar.gz"
  MillerSourceSha256* =
    "708dccaf6f4772f497888e2a1646fa337231aeaf0f922e6a5d7faf78bd504b60"
  MillerMainPackage* = "./cmd/mlr"
  MillerLdflags* = "-s -w"
    ## Upstream's release build strips the symbol table and DWARF
    ## (goreleaser's default); nothing is stamped, see the header.

package millerSource:
  versions:
    "6.24.0":
      sourceRevision = "v" & MillerVersion
      sourceUrl = MillerSourceUrl
      sourceRepository = "https://github.com/johnkerl/miller.git"

  fetch:
    url: "https://github.com/johnkerl/miller/releases/download/v6.24.0/miller-6.24.0.tar.gz"
    sha256: "708dccaf6f4772f497888e2a1646fa337231aeaf0f922e6a5d7faf78bd504b60"
    # The release tarball wraps its tree in one `miller-<version>/`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go 1.26.10` in go.mod is a minimum toolchain, not a language floor.
    # cgo is off, so Go is the whole toolchain.
    "go >=1.26.10"

  config:
    discard

  executable mlr:
    discard

  build:
    setCurrentOwningPackageOverride("millerSource")
    try:
      let pkg = go_package(
        binaryName = "mlr",
        mainPackage = MillerMainPackage,
        ldflags = MillerLdflags,
      )
      discard pkg.executable("mlr")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
