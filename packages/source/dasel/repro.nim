## `dasel` from source: dasel 3, built from the tag `v3.12.0` as one
## pure-Go, statically linked executable.
##
## ## What the version pins
##
## 3.12.0, the version `packages/interfaces/dasel` fetches as release
## executables: an alternative realization of one package, not a second
## package.
##
## The source is GitHub's archive of the tag `v3.12.0` (commit
## b5b06c449f85), which wraps the tree in one `dasel-3.12.0/` directory.
## Upstream attaches no source archive to the release and publishes no
## checksums. The SHA-256 below was NOT computed over a download of this
## URL, and no mirror served a copy on 2026-12-10, the day after the
## release: it is the digest Homebrew's formula, Termux's build script and
## the AUR's PKGBUILD each publish for this tag archive, and `git archive` of
## the tag, compressed as GitHub compresses tag archives, reproduces exactly
## those bytes. The first fetch from the URL checks it.
##
## `go.mod` says `go 1.25`, a minimum toolchain, which is what
## `nativeBuildDeps` asks for.
##
## ## How it is built, and from what prior art
##
## nixpkgs (`pkgs/by-name/da/dasel/package.nix` at nixpkgs master
## c74babbe8f52, still at 3.11.2) builds the module's one command with
## `-s`, `-w` and
## `-X github.com/tomwright/dasel/v3/internal.Version=v${finalAttrs.version}`
## as its `ldflags`, and exposes no override options. Upstream's release
## build (`.github/workflows/build.yaml`) runs `CGO_ENABLED=0 go build` of
## `./cmd/dasel` with the same three flags. This recipe builds the same
## command the same way. The version stamp is load-bearing: without it
## `dasel version` prints `development`; with it, `3.12.0` (the code drops
## the `v`). cgo is off, as `go_package` always has it; `go_package` also
## passes `-trimpath`, which upstream's build does not. Spack has no dasel
## package.
##
## Not built here: shell completions and the man page, which dasel generates
## at run time (`dasel completion`, `dasel man`) and nixpkgs does not install
## either.
##
## ## Build status
##
## Built in the cloud sandbox (V2) on 2026-12-10: a path-mode `repro build`
## of this directory with Go 1.27.4 produced a static, stripped `dasel`,
## which reports `3.12.0`, turns a CSV file into JSON and back byte for
## byte, and answers a selector query. That build did not download the
## archive: the sandbox cannot reach GitHub's archive endpoint, so the fetch
## cache was seeded with the `git archive` reproduction described above,
## which the fetch step's digest check accepted. The first download from
## the URL is therefore still the first check of this digest against
## GitHub's own bytes. The contract test beside this file checks the pins,
## the toolchain floor and the flags.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DaselVersion* = "3.12.0"
  DaselCommit* = "b5b06c449f85c1a4c1840d8e4629c2e44c2cc9fb"
    ## The commit the `v3.12.0` tag names; recorded for review only.
  DaselSourceUrl* = "https://github.com/TomWright/dasel/archive/refs/tags/v" &
    DaselVersion & ".tar.gz"
  DaselSourceSha256* =
    "1564a6a5b7c8c83a25ba9b54a6f2785de9f082f8e3e56beb581dfbb1573fc63a"
  DaselMainPackage* = "./cmd/dasel"
  DaselLdflags* = "-s -w -X github.com/tomwright/dasel/v3/internal.Version=v" &
    DaselVersion
    ## nixpkgs' and upstream's release flags: stripped, and the version
    ## stamped into the variable `dasel version` prints.

package daselSource:
  versions:
    "3.12.0":
      sourceRevision = "v" & DaselVersion
      sourceUrl = DaselSourceUrl
      sourceRepository = "https://github.com/TomWright/dasel.git"

  fetch:
    url: "https://github.com/TomWright/dasel/archive/refs/tags/v3.12.0.tar.gz"
    sha256: "1564a6a5b7c8c83a25ba9b54a6f2785de9f082f8e3e56beb581dfbb1573fc63a"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go 1.25` in go.mod is a minimum toolchain. cgo is off, so Go is the
    # whole toolchain.
    "go >=1.25"

  config:
    discard

  executable dasel:
    discard

  build:
    setCurrentOwningPackageOverride("daselSource")
    try:
      let pkg = go_package(
        binaryName = "dasel",
        mainPackage = DaselMainPackage,
        ldflags = DaselLdflags,
      )
      discard pkg.executable("dasel")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
