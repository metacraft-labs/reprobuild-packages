## `gh` from source -- the GitHub command-line client (github.com/cli/cli).
##
## Source: a `git archive` of the v2.93.0 tag's commit,
## f96972ce1c11fdb8eaa556257fde962a363dffde (the tag is lightweight, so the
## tag ref is the commit). Upstream publishes checksums for its release
## binaries but none for a source archive, and GitHub's tag tarball could not
## be downloaded where this recipe was written, so the digest below was
## computed over the archive this fetch writes (`git archive --format=tar
## HEAD` of a depth-1 fetch of that commit, with git 2.43.0), in two separate
## fetches, with identical bytes (2026-12-10). Those bytes depend on the git
## that writes them; the commit's tree id, `GhTreeId`, does not. With
## `REPRO_PACKAGES_VERIFY_DOWNLOADS=1` the contract test fetches the commit and
## checks both, so a digest mismatch caused by another git shows up next to a
## tree id that still agrees. Not built by `repro`. The same module download
## and `go build` flags, run by hand with go.dev's Go 1.26.10 (the catalog's
## Linux Go), produced a `gh` that reports `gh version 2.93.0 (2026-05-27)`.
##
## ## What the version pins
##
## 2.93.0, the version the public `gh` interface (reprobuild's standard
## library) fetches as a release archive: an alternative realization of one
## package, not a second package. Upstream's newest release, 2.106.1, needs
## Go 1.27, which the catalog does not offer yet; moving this recipe and the
## interface's archives to it is one change, made together.
##
## ## Build
##
## `go.mod` names the module `github.com/cli/cli/v2`, with `go 1.26.0` and
## `toolchain go1.26.3`, and the command lives at `./cmd/gh`. The build is
## pure Go: upstream's Linux release sets `CGO_ENABLED=0` and no build tags,
## which is what `go_package` does. The optional `updateable` tag (update
## notices, for package managers that do not update gh themselves) stays off,
## as in upstream's own build, nixpkgs and Spack.
##
## The version is stamped where upstream's `script/build.go` and release
## configuration stamp it: `internal/build.Version` (otherwise `DEV`) and
## `internal/build.Date`. The date is the commit's (2026-05-27 in UTC), as
## nixpkgs derives it from `SOURCE_DATE_EPOCH`, rather than the day of a
## build, so it does not change from one build to the next.
##
## ## Prior art
##
## Spack (`gh/package.py`) carries this same 2.93.0: it builds `cmd/gh` with
## the `Version` stamp only and installs completions. Nixpkgs
## (`pkgs/by-name/gh/gh/package.nix`, at a newer release) runs upstream's
## `make bin/gh` with `GH_VERSION` set, then installs man pages and shell
## completions and wraps `gh` to default `GH_TELEMETRY` to false. Neither
## exposes a build option, so there is none to mirror. This recipe publishes
## the program only: `gh completion -s <shell>` produces completions at run
## time, and telemetry is the user's choice through `GH_TELEMETRY` or
## `DO_NOT_TRACK`, not something a build recipe sets.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this archive, verified by `go mod download`; see
## `go_package`'s docstring.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GhVersion* = "2.93.0"
  GhCommit* = "f96972ce1c11fdb8eaa556257fde962a363dffde"
  GhTreeId* = "e824e379def9172966e99cd116d373e5028d1ab4"
    ## The tree of `GhCommit`: what the archive holds, whatever git wrote it.
  GhArchiveSha256* =
    "09462d9e8faf6a1b16baad62ccb5f33f08fc6e65d4b06952b6ff476d3c0cee5d"
  GhCommitDate* = "2026-05-27"
  GhRepository* = "https://github.com/cli/cli"
  GhBuildPackage* = "github.com/cli/cli/v2/internal/build"
  GhLdflags* = "-X " & GhBuildPackage & ".Version=" & GhVersion &
    " -X " & GhBuildPackage & ".Date=" & GhCommitDate
    ## Passed to `go build` as is; the contract test reads it back.

package ghSource:
  versions:
    "2.93.0":
      sourceRevision = "v" & GhVersion
      sourceUrl = GhRepository
      sourceRepository = GhRepository & ".git"

  fetch:
    gitUrl: GhRepository & ".git"
    gitRevision: GhCommit
    sha256: GhArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum. Its `toolchain go1.26.3` line only
    # asks a Go older than that to switch.
    "go >=1.26"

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
        ldflags = GhLdflags,
      )
      discard pkg.executable("gh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
