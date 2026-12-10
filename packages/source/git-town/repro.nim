## git-town, branch workflow automation for git, built from its release tag.
##
## Source: GitHub's archive of the tag v24.2.0, the latest stable release.
## Upstream publishes no checksum for it. The SHA-256 below is over bytes
## produced here: `git archive --format=tar --prefix=git-town-24.2.0/ v24.2.0
## | gzip -cn` from a clone of the tag (commit dfc1fb6b, tree f014c70a),
## which reproduces GitHub's archive; Homebrew's formula records the same
## digest for that URL. Not built yet.
##
## The Go module is `github.com/git-town/git-town/v24`, its main package is
## the module root, and the closure is pinned by the `go.sum` inside the
## archive (see `shfmt`). Pure Go: no C toolchain.
##
## Two things the build needs that the catalog's Go constructor and
## toolchain do not provide yet, so this recipe is expected to stop before
## compiling until they do:
##
## - `go.mod` requires Go 1.27 (a minimum toolchain since Go 1.21), and the
##   newest Go the catalog realizes is 1.26.
## - The tree carries a `go.work` (the module plus its lint tools), and
##   `go_package` runs `go` with `GOFLAGS=-mod=mod`, which Go refuses in
##   workspace mode. `GOWORK=off` builds the module alone, which is what
##   upstream's release does; the recipe passes it as `extraEnv`, which the
##   constructor accepts but does not forward to its actions yet.
##
## Flags: `-s -w`, as Nixpkgs (`pkgs/by-name/gi/git-town`) and upstream's
## GoReleaser configuration build it. The version is a constant in the source
## (`internal/config.GitTownVersion`), so nothing is stamped: the `-X` flags
## Nixpkgs passes name `src/cmd` variables that no longer exist.
##
## Options: none. Nixpkgs exposes no override and Spack has no git-town
## package. Every command runs `git` (Nixpkgs wraps the binary with git on
## `PATH`), so `git` is a run-time dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitTownVersion* = "24.2.0"
  GitTownSourceRepository* = "https://github.com/git-town/git-town"
  GitTownSourceUrl* = GitTownSourceRepository & "/archive/refs/tags/v" &
    GitTownVersion & ".tar.gz"
  GitTownSourceSha256* =
    "592e067a54712b36c5eac50af2cf8aa6d4030359f5fad3b16fe5779e0eed1aeb"
  GitTownLdflags* = "-s -w"
  GitTownBuildEnv* = [("GOWORK", "off")]
    ## Module mode: the archive's `go.work` would otherwise put the build in
    ## workspace mode, where `-mod=mod` is refused.

package gitTownSource:
  versions:
    "24.2.0":
      sourceRevision = "v" & GitTownVersion
      sourceUrl = GitTownSourceUrl
      sourceRepository = GitTownSourceRepository & ".git"

  fetch:
    url: GitTownSourceUrl
    sha256: GitTownSourceSha256
    # The tag archive wraps its tree in `git-town-<version>/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` requires 1.27; `cgo` stays off, so Go is the whole
    # toolchain.
    "go >=1.27"

  config:
    discard

  executable `git-town`:
    discard

  build:
    setCurrentOwningPackageOverride("gitTownSource")
    try:
      let pkg = go_package(
        binaryName = "git-town",
        mainPackage = ".",
        ldflags = GitTownLdflags,
        extraEnv = @GitTownBuildEnv,
      )
      discard pkg.executable("git-town")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "git"
