## `act` from source -- runs GitHub Actions workflows locally
## (github.com/nektos/act).
##
## Source: a `git archive` of the commit the v0.2.99 tag points at,
## 9ae6f10002ba61c3af7112d2a2df1458e22d872a. Upstream publishes checksums for
## its release archives but none for a source archive, so the digest below
## was computed over the archive this fetch writes (`git archive --format=tar
## HEAD` of a depth-1 fetch of that commit, with git 2.43.0), twice, with
## identical bytes (2026-12-10). The archive's bytes depend on the git that
## writes it; the commit's tree id, `ActTreeId`, does not. Not built by
## `repro`: `go.mod` asks for a Go newer than any the catalog offers (see
## "Build"). The same module download and `go build` flags, run by hand with
## go.dev's Go 1.27.4 (2026-12-10), produced an `act` that reports
## `act version 0.2.99`; Go 1.26.10 refuses the module.
##
## ## What the version pins
##
## 0.2.99, the version `packages/interfaces/act` fetches as a release
## archive: an alternative realization of one package, not a second package.
##
## ## Build
##
## `go.mod` names the module `github.com/nektos/act`, with `go 1.26.11` and
## no `toolchain` line; `main.go` is at the module root. The build is pure Go:
## upstream releases with `CGO_ENABLED=0` and no build tags, which is what
## `go_package` does. Upstream's optional `WITHOUT_DOCKER` tag builds a stub
## without the container runner, which only its CI uses; it stays off.
##
## The version is stamped as upstream's release configuration and Makefile
## do, through `main.version`. Without it `act --version` falls back to the
## `VERSION` file in the tree, which upstream does not bump at release and
## which reads 0.2.91 at this commit.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/ac/act/package.nix`) builds the same release with
## `buildGoModule` and the same `main.version` stamp (plus `-s -w`), with its
## tests off. Spack has no `act` package. Neither exposes a build option, so
## there is none to mirror.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this archive, verified by `go mod download`; see
## `go_package`'s docstring.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ActVersion* = "0.2.99"
  ActCommit* = "9ae6f10002ba61c3af7112d2a2df1458e22d872a"
  ActTreeId* = "1b07cb302c39d71d0304fac4b69514804dd63802"
    ## The tree of `ActCommit`: what the archive holds, whatever git wrote it.
  ActRepository = "https://github.com/nektos/act"

package actSource:
  versions:
    "0.2.99":
      sourceRevision = "v" & ActVersion
      sourceUrl = ActRepository
      sourceRepository = ActRepository & ".git"

  fetch:
    gitUrl: ActRepository & ".git"
    gitRevision: ActCommit
    sha256: "11d6da07df5b9283c10a5b9f77384eeac8846bc4635b2c7bcc65e73fabdc8d7f"
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.26.11`: a minimum. With no `toolchain` line, an
    # older Go would try to download that release, which the offline build
    # forbids.
    "go >=1.26.11"

  config:
    discard

  executable act:
    discard

  build:
    setCurrentOwningPackageOverride("actSource")
    try:
      let pkg = go_package(
        binaryName = "act",
        mainPackage = ".",
        ldflags = "-X main.version=" & ActVersion,
      )
      discard pkg.executable("act")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
