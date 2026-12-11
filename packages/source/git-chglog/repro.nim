## `git-chglog` from source: a CHANGELOG generator driven by a repository's
## tags and commit messages.
##
## git-chglog reads a repository's tags and commits through `git`, groups the
## commits it parses with a configurable pattern, and renders a changelog
## from a Go template (`.chglog/config.yml` and `CHANGELOG.tpl.md`, which its
## `--init` flag writes). One command, `./cmd/git-chglog`, and no cgo.
##
## ## What the version pins
##
## 0.15.4, tag `v0.15.4` (commit `d7f33d07…`), upstream's latest release
## (February 2023; nothing has been tagged since). The command's version is
## `main.version`, set only at link time; without it urfave/cli hides the
## version flag and `git-chglog --version` runs the changelog action
## instead. The recipe stamps `0.15.4`, the value upstream's release build
## gives it (goreleaser's default `-X main.version={{.Version}}`, which drops
## the tag's `v`), with goreleaser's `-s -w`, so `git-chglog --version`
## prints `git-chglog version 0.15.4`, as the release binary does.
##
## `go.mod` says `go 1.19`, a language floor only. The recipe asks for Go 1.26
## (`go >=1.26`), so the build gets the catalog's supported Go rather than the
## oldest Go that compiles it, whose `net/http` and `crypto/tls` are out of
## support.
##
## ## The source digest
##
## The fetch pins the GitHub tag archive, as every Go recipe here does.
## Upstream publishes `checksums.txt` for its release binaries, not for this
## archive, so `GitChglogSourceSha256` was computed over bytes made from the
## tag's git objects, fetched with `git`, by the command GitHub's archives are
## made with: `git archive --format=tar --prefix=git-chglog-0.15.4/ v0.15.4 |
## gzip -cn` (git 2.43.0, gzip 1.12). That command gives back, byte for byte,
## the digests this catalog took from real downloads for `shfmt` 3.12.0 and
## `addlicense` 1.2.0. No packager records a SHA-256 of this archive; the AUR
## (`git-chglog` 0.15.4-1) records its SHA-512, and the same bytes give that
## SHA-512. The fetch checks the digest, so a different archive is refused,
## never built.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`'s docstring).
##
## ## Prior art, and what this recipe does differently
##
## Nixpkgs (`pkgs/by-name/gi/git-chglog/package.nix`, 0.15.4 at the catalog's
## pinned revision and on master) builds `cmd/git-chglog` with `-s -w
## -X=main.Version=v${version}`. The variable is `main.version`, so that flag
## changes nothing and Nixpkgs' `git-chglog --version` runs the changelog
## action instead of printing a version; this recipe stamps the real variable.
## Spack has no git-chglog package. Neither exposes a build option, so the
## recipe has none. Nixpkgs runs the command package's tests; this recipe,
## like the catalog's other Go recipes, does not. The program cannot work
## without `git`, so the recipe declares it as a runtime dependency, where
## Nixpkgs leaves it to `PATH`.
##
## Built in the cloud sandbox (V2): `repro build --tool-provisioning=path
## packages/source/git-chglog`, with an engine built from the reprobuild
## revision `repro.lock` pins and go.dev's Go 1.26.10 (the catalog's pinned
## archive) on `PATH`. The archive described above was placed in the fetch's
## download slot, and the recipe's sha256 check passed on it. The result is
## one static executable; `git-chglog --version` printed `git-chglog version
## 0.15.4`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitChglogVersion* = "0.15.4"
  GitChglogCommit* = "d7f33d0797db87da8e6808a79a31089279644f92"
    ## The commit `refs/tags/v0.15.4` names.
  GitChglogSourceUrl* =
    "https://github.com/git-chglog/git-chglog/archive/refs/tags/v0.15.4.tar.gz"
  GitChglogSourceSha256* =
    "2351cb4ca5fde61ddc844d210dc5481c7361cfb99f70f35140a57ef6cb5cb311"
  GitChglogMainPackage* = "./cmd/git-chglog"
  GitChglogLdflags* = "-s -w -X main.version=" & GitChglogVersion

package gitChglogSource:
  versions:
    "0.15.4":
      sourceRevision = "v" & GitChglogVersion
      sourceUrl = GitChglogSourceUrl
      sourceRepository = "https://github.com/git-chglog/git-chglog.git"

  fetch:
    url: "https://github.com/git-chglog/git-chglog/archive/refs/tags/v0.15.4.tar.gz"
    sha256: "2351cb4ca5fde61ddc844d210dc5481c7361cfb99f70f35140a57ef6cb5cb311"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.19`, a language floor; the recipe asks for the
    # catalog's supported Go 1.26.
    "go >=1.26"

  config:
    discard

  executable `git-chglog`:
    discard

  build:
    setCurrentOwningPackageOverride("gitChglogSource")
    try:
      let pkg = go_package(
        binaryName = "git-chglog",
        # The library is the module root; the command is under `cmd/`.
        mainPackage = GitChglogMainPackage,
        ldflags = GitChglogLdflags,
      )
      discard pkg.executable("git-chglog")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # git-chglog reads the repository's tags and commits through `git`.
    "git"
