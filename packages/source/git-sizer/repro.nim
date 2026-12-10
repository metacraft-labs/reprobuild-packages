## git-sizer, the repository size analyser, built from its release tag.
##
## Source: GitHub's archive of the tag v1.6.0, the latest stable release.
## Upstream publishes no checksum for it. The SHA-256 below is over bytes
## produced here: `git archive --format=tar --prefix=git-sizer-1.6.0/ v1.6.0
## | gzip -cn` from a clone of the tag (commit 420f73b2, tree a9147917),
## which reproduces GitHub's archive; Homebrew's formula records the same
## digest for that URL. Not built yet.
##
## The Go module is `github.com/github/git-sizer`, its main package is the
## module root, and `go.mod` requires Go 1.17. The dependency closure is
## pinned by the `go.sum` inside the archive (see `shfmt`). Pure Go: no C
## toolchain.
##
## Flags: `-s -w`, as Nixpkgs (`pkgs/by-name/gi/git-sizer`) builds it, and
## the version stamped into `main.ReleaseVersion`, as upstream's
## `make releases` does, so `git-sizer --version` prints
## `git-sizer release 1.6.0` like the release archive's binary. Nixpkgs
## stamps `main.BuildVersion` instead, which prints `git-sizer build 1.6.0`;
## the release spelling is kept so the two realizations of this package
## answer the same.
##
## Options: none. Nixpkgs exposes no override and Spack has no git-sizer
## package. git-sizer reads the repository through `git cat-file` and
## `git for-each-ref`, so `git` is a run-time dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitSizerVersion* = "1.6.0"
  GitSizerSourceRepository* = "https://github.com/github/git-sizer"
  GitSizerSourceUrl* = GitSizerSourceRepository & "/archive/refs/tags/v" &
    GitSizerVersion & ".tar.gz"
  GitSizerSourceSha256* =
    "2c6355a9ccdaa6bbe03fa309e087483961afefcfbf354491a419e1d5e6c1bbd1"
  GitSizerLdflags* = "-s -w -X main.ReleaseVersion=" & GitSizerVersion

package gitSizerSource:
  versions:
    "1.6.0":
      sourceRevision = "v" & GitSizerVersion
      sourceUrl = GitSizerSourceUrl
      sourceRepository = GitSizerSourceRepository & ".git"

  fetch:
    url: GitSizerSourceUrl
    sha256: GitSizerSourceSha256
    # The tag archive wraps its tree in `git-sizer-<version>/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` requires 1.17; `cgo` stays off, so Go is the whole
    # toolchain.
    "go >=1.17"

  config:
    discard

  executable `git-sizer`:
    discard

  build:
    setCurrentOwningPackageOverride("gitSizerSource")
    try:
      let pkg = go_package(
        binaryName = "git-sizer",
        mainPackage = ".",
        ldflags = GitSizerLdflags,
      )
      discard pkg.executable("git-sizer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "git"
