## `gh` from source -- the GitHub command-line client (github.com/cli/cli).
##
## Source: a `git archive` of the v2.106.1 tag's commit,
## 9171e63e7e6028db976bd064d9f65ce62c93d2ff (the tag is lightweight, so the
## tag ref is the commit). Upstream publishes checksums for its release
## binaries but none for a source archive, so the digest below was computed
## over the archive this fetch writes (`git archive --format=tar HEAD` of a
## depth-1 fetch of that commit, with git 2.43.0), twice, with identical bytes
## (2026-12-10). The archive's bytes depend on the git that writes it; the
## commit's tree id, `GhTreeId`, does not. Not built by `repro`: `go.mod` asks
## for a Go newer than any the catalog offers (see "Build"). The same module
## download and `go build` flags, run by hand with go.dev's Go 1.27.4
## (2026-12-10), produced a `gh` that reports `gh version 2.106.1 (2026-12-03)`.
##
## ## Identity
##
## The public `gh` interface belongs to reprobuild's standard library, whose
## release-archive arms pin 2.93.0; this recipe builds the newer 2.106.1, the
## latest release. Moving the interface's archives to the same release is a
## change to the standard library.
##
## ## Build
##
## `go.mod` names the module `github.com/cli/cli/v2`, with `go 1.27.0` and
## `toolchain go1.27.4`, and the command lives at `./cmd/gh`. The build is
## pure Go: upstream's Linux release sets `CGO_ENABLED=0` and no build tags,
## which is what `go_package` does. The optional `updateable` tag (update
## notices, for package managers that do not update gh themselves) stays off,
## as in upstream's own build, nixpkgs and Spack.
##
## The version is stamped where upstream's `script/build.go` and release
## configuration stamp it: `internal/build.Version` (otherwise `DEV`) and
## `internal/build.Date`. The date is the commit's (2026-12-03 in UTC), as
## nixpkgs derives it from `SOURCE_DATE_EPOCH`, rather than the day of a
## build, so it does not change from one build to the next.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/gh/gh/package.nix`) runs upstream's
## `make bin/gh` with `GH_VERSION` set, then installs man pages and shell
## completions and wraps `gh` to default `GH_TELEMETRY` to false. Spack
## (`gh/package.py`) builds `cmd/gh` with the `Version` stamp only and
## installs completions. Neither exposes a build option, so there is none to
## mirror. This recipe publishes the program only: `gh completion -s
## <shell>` produces completions at run time, and telemetry is the user's
## choice through `GH_TELEMETRY` or `DO_NOT_TRACK`, not something a build
## recipe sets.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this archive, verified by `go mod download`; see
## `go_package`'s docstring.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GhVersion* = "2.106.1"
  GhCommit* = "9171e63e7e6028db976bd064d9f65ce62c93d2ff"
  GhTreeId* = "b9183eb3fa1a084af190060e7af19d3050b4fa5c"
    ## The tree of `GhCommit`: what the archive holds, whatever git wrote it.
  GhCommitDate* = "2026-12-03"
  GhRepository = "https://github.com/cli/cli"
  GhBuildPackage = "github.com/cli/cli/v2/internal/build"

package ghSource:
  versions:
    "2.106.1":
      sourceRevision = "v" & GhVersion
      sourceUrl = GhRepository
      sourceRepository = GhRepository & ".git"

  fetch:
    gitUrl: GhRepository & ".git"
    gitRevision: GhCommit
    sha256: "7ffc28ecfad1c1ddde432fe6019b20def1517700f609c50169072a6de52b48c1"
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.27.0`: a minimum. An older Go would try to switch
    # to `toolchain go1.27.4` by downloading it, which the offline build
    # forbids.
    "go >=1.27"

  config:
    discard

  executable gh:
    discard

  build:
    setCurrentOwningPackageOverride("ghSource")
    try:
      let pkg = go_package(
        binaryName = "gh",
        mainPackage = "./cmd/gh",
        ldflags = "-X " & GhBuildPackage & ".Version=" & GhVersion &
          " -X " & GhBuildPackage & ".Date=" & GhCommitDate,
      )
      discard pkg.executable("gh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
