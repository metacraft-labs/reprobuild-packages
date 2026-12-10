## `lf` from source: "list files", the terminal file manager written in Go.
##
## Upstream: https://github.com/gokcehan/lf. Pure Go (`CGO_ENABLED=0`, as
## upstream's `gen/build.sh` builds its releases), one main package at the
## module root, built through the `from-source-go` shape `shfmt` introduced.
##
## ## What the version pins
##
## Release r42, upstream's latest. lf's tags are not semantic versions, so the
## Go module proxy knows the release only as the pseudo-version
## `v0.0.0-20260731071221-5b6c393d5479`, and GitHub's tag archives are not
## reachable from every build host. The source is therefore a `git archive`
## of the tag's commit, verified against the SHA-256 below, which was taken
## over the archive of a clone made for this recipe (2026-12-10, git 2.43.0).
## The bytes of a `git archive` stream depend on git's tar writer as well as
## on the tree, so a mismatch after a git upgrade is checked against the tree
## first: `git rev-parse <commit>^{tree}` is `LfTreeId` whatever git wrote the
## archive.
##
## Not built yet: `go_package` fetches only `url:` sources and does not yet
## unpack a `gitUrl:` archive, so a path-mode build stops at the fetch.
##
## ## How the module closure is pinned
##
## By the `go.sum` inside the tree (ten modules, all linked into the binary),
## verified by the constructor's `go mod download`, as for `shfmt`. The
## `go.mod` directive is `go 1.25.0`, hence the toolchain bound.
##
## ## Version stamping
##
## `-X main.gVersion=r42` is what upstream's release build stamps; without it
## `lf -version` prints only the Go version, because a build from an archive
## carries no VCS information. `-s -w` match upstream's flags too. Nixpkgs
## (`pkgs/by-name/lf/lf/package.nix`) uses the same ldflags; it builds with
## cgo and therefore adds the `osusergo` tag, which a cgo-free build does not
## need. Spack has no lf package.
##
## ## What is not installed
##
## Only `bin/lf`. Nixpkgs also installs `lf.1`, `lf.desktop` and the shell
## completions from `etc/`; the Go constructor stages binaries only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LfVersion* = "r42"
  LfCommit* = "5b6c393d547970a264bd4f0a78fd6513227f8e10"
  LfGitUrl* = "https://github.com/gokcehan/lf"
  LfArchiveSha256* =
    "245f2ebf3bbf8d924763d0090c7110bc7a63298e187abe83295d4d083b8ea482"
    ## `git archive --format=tar <LfCommit> | sha256sum`, git 2.43.0.
  LfTreeId* = "0380fe741849e8bd6c270605ca476908c007d3fb"
  LfLdflags* = "-s -w -X main.gVersion=" & LfVersion

package lfSource:
  versions:
    "r42":
      sourceRevision = LfCommit
      sourceUrl = LfGitUrl
      sourceRepository = LfGitUrl

  fetch:
    gitUrl: LfGitUrl
    gitRevision: LfCommit
    sha256: LfArchiveSha256
    # `git archive` has no top-level directory: `go.mod` lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `go.mod` says `go 1.25.0`; an older go would try to download a newer
    # toolchain, which the offline build refuses.
    "go >=1.25"
    # The fetch clones the tag and writes the archive it verifies.
    "git"

  config:
    discard

  executable lf:
    discard

  build:
    setCurrentOwningPackageOverride("lfSource")
    try:
      let pkg = go_package(
        binaryName = "lf",
        mainPackage = ".",
        ldflags = LfLdflags,
      )
      discard pkg.executable("lf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
