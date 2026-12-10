## `git-who` from source: git blame by author, summed over whole trees.
##
## ## What the version pins
##
## 1.3, upstream's newest release (tag `v1.3`, commit `aa656b0`). Upstream
## publishes no checksum for its source archive. The SHA-256 below was
## computed over the GitHub tag archive rebuilt here from the tag with
## `git archive --prefix=git-who-1.3/ v1.3 | gzip -n` (2026-12-10), the way
## GitHub produces it; the rebuilt bytes equal the digest Homebrew, FreeBSD
## ports and MacPorts each pin for that archive URL. The archive URL itself
## did not answer from the sandbox that wrote this recipe.
##
## Build status: built in the cloud sandbox (V2). The archive above was
## placed in the fetch cache first, so that build checked its digest but
## did not download it; the module closure came through the Go proxy.
##
## ## The build
##
## A single Go module (`github.com/sinclairtarget/git-who`, `go 1.23`)
## whose main package is the module root. No file in the module or in its
## five dependency modules needs cgo for linux/amd64, so the constructor's
## default (cgo off) applies and the Go toolchain is the whole build
## dependency. The closure is pinned by the `go.sum` in the archive (see
## `packages/source/shfmt` for why the Go shape has no committed manifest).
##
## Upstream stamps two variables at link time, `main.Version` (`git describe
## --tags`) and `main.Commit` (`git rev-parse --short HEAD`), in its Rakefile;
## a tarball has no git metadata, so without them `git-who --version` prints
## `unknown unknown`. The recipe passes the values upstream's release build
## of this tag would: `v1.3` and `aa656b0`. Upstream also passes `-s -w`;
## the recipe leaves stripping to the install mirror, as the other Go
## recipes here do.
##
## git-who runs `git` from `PATH` for every query, so `git` is a runtime
## dependency.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/gi/git-who/package.nix`: `buildGoModule` from the
## same tag, no ldflags (so its build reports `unknown unknown`), no
## patches, no override arguments, tests off because they need git
## submodules the archive does not carry. Spack does not package it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitWhoVersion* = "1.3"
  GitWhoTag* = "v" & GitWhoVersion
  GitWhoCommit* = "aa656b0"
    ## The short commit the tag points at (aa656b041068cc7f83ceeba17fc430bd38fdca9f).
  GitWhoSourceUrl* =
    "https://github.com/sinclairtarget/git-who/archive/refs/tags/" &
      GitWhoTag & ".tar.gz"
  GitWhoSourceSha256* =
    "7af9950b8786a52e71e80457986f8b961064dc39923de1e330bc9fede42feef4"
  GitWhoLdflags* =
    "-X main.Version=" & GitWhoTag & " -X main.Commit=" & GitWhoCommit

package gitWhoSource:
  versions:
    "1.3":
      sourceRevision = GitWhoTag
      sourceUrl = GitWhoSourceUrl
      sourceRepository = "https://github.com/sinclairtarget/git-who.git"

  fetch:
    url: GitWhoSourceUrl
    sha256: GitWhoSourceSha256
    # A GitHub tag archive wraps its tree in one `git-who-1.3` directory,
    # so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    # `go.mod` declares `go 1.23`.
    "go >=1.23"

  config:
    discard

  executable `git-who`:
    discard

  build:
    setCurrentOwningPackageOverride("gitWhoSource")
    try:
      let pkg = go_package(
        binaryName = "git-who",
        # `main.go` sits at the module root.
        mainPackage = ".",
        ldflags = GitWhoLdflags,
      )
      discard pkg.executable("git-who")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Every query runs `git log` and friends through `exec.Command("git")`.
    "git"
