## `gh-dash` from source: a terminal dashboard for GitHub pull requests and
## issues.
##
## gh-dash shows configurable sections of pull requests and issues (by
## search filter), with previews, and acts on them (checkout, comment,
## review, merge) from the keyboard. It is also installable as a `gh`
## extension (`gh dash`); this recipe builds the standalone `gh-dash`
## command. It talks to GitHub with the token `gh` stores, or one in
## `GH_TOKEN`. One command, the module root, and no cgo.
##
## ## What the version pins, and why not the newest release
##
## 4.25.2, tag `v4.25.2` (commit `a613ef74…`). Every newer release, 4.26.0
## through 4.27.0, says `go 1.27.1` in `go.mod`; the catalog's newest Go is
## 1.26.10, and Go older than a module's `go` line downloads a newer
## toolchain by itself (`GOTOOLCHAIN=auto` in go.dev's builds), so they
## would build with a compiler the recipe does not declare. 4.25.2 is the
## newest release whose `go.mod` (`go 1.25.8`) the catalog's Go satisfies;
## it differs from 4.25.1 only by the fix that keeps the dashboard from
## exiting outside a git repository. Moving to 4.27 waits on a Go 1.27 in
## the catalog, not on this recipe.
##
## The version is `cmd.Version` (default `dev`). Upstream's release build
## means to stamp it, but its `.goreleaser.yaml` names the package without
## the module's `/v4` suffix, so the linker ignores those flags. The recipe
## uses the path Nixpkgs uses, `github.com/dlvhdr/gh-dash/v4/cmd.Version`,
## with `-s -w`, so `gh-dash --version` reports `gh-dash version 4.25.2`
## (after the logo, then the OS and architecture). `--version` is answered
## before any configuration, git or GitHub lookup, so it needs no token, no
## network and no terminal.
##
## `go.mod` says `go 1.25.8`: a minimum toolchain, so the recipe asks for at
## least that.
##
## ## The source digest
##
## The fetch pins the GitHub tag archive, as every Go recipe here does.
## Upstream publishes `checksums.txt` for its release binaries, not for this
## archive, and the archive host refused the session that wrote this recipe,
## so `GhDashSourceSha256` was computed over bytes made from the tag's git
## objects, fetched with `git`, by the command GitHub's archives are made
## with: `git archive --format=tar --prefix=gh-dash-4.25.2/ v4.25.2 | gzip
## -cn` (git 2.43.0, gzip 1.12). That command gives back, byte for byte, the
## digests this catalog took from real downloads for `shfmt` 3.12.0 and
## `addlicense` 1.2.0, and its result here equals the SHA-256 that the AUR
## (`gh-dash` 4.25.2) and the Termux User Repository (`tur/gh-dash`) record
## for this URL. The fetch checks the digest, so a different archive is
## refused, never built.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`'s docstring).
##
## ## Prior art, and what this recipe does differently
##
## Nixpkgs (`pkgs/by-name/gh/gh-dash/package.nix`: 4.18.0 at the catalog's
## pinned revision, 4.27.0 with Go 1.27 on master) builds the module root
## with the ldflags above, runs upstream's tests except one that needs the
## network, and checks `gh-dash --version`. Spack has no gh-dash package.
## Neither exposes a build option, so the recipe has none. Upstream's
## release build also passes `-tags nodbus`, which makes desktop
## notifications run `notify-send` instead of speaking D-Bus in Go; the
## recipe follows Nixpkgs and keeps the default. Like the catalog's other Go
## recipes, it does not run upstream's tests.
##
## Built in the cloud sandbox (V2): `repro build --tool-provisioning=path
## packages/source/gh-dash`, with an engine built from the reprobuild revision
## `repro.lock` pins and go.dev's Go 1.26.10 (the catalog's pinned archive)
## on `PATH`. The archive host refused the sandbox, so the fetch read the
## archive described above from its scratch directory, and the recipe's
## sha256 check passed on it. The result is one static executable;
## `gh-dash --version`, run with an empty environment, a fresh `HOME`, no
## network and no terminal, printed `gh-dash version 4.25.2` after the
## logo and wrote nothing.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GhDashVersion* = "4.25.2"
  GhDashCommit* = "a613ef744c99ef8d8ead33467813c6ee6086af52"
    ## The commit `refs/tags/v4.25.2` names.
  GhDashSourceUrl* =
    "https://github.com/dlvhdr/gh-dash/archive/refs/tags/v4.25.2.tar.gz"
  GhDashSourceSha256* =
    "4da2286f02fb513ad06f0fdae70d146933f03718165160318f4f31192efee40d"
  GhDashVersionVar* = "github.com/dlvhdr/gh-dash/v4/cmd.Version"
    ## The module is `github.com/dlvhdr/gh-dash/v4`; without `/v4` the
    ## linker ignores the flag, as it does for upstream's release build.
  GhDashLdflags* = "-s -w -X " & GhDashVersionVar & "=" & GhDashVersion

package ghDashSource:
  versions:
    "4.25.2":
      sourceRevision = "v" & GhDashVersion
      sourceUrl = GhDashSourceUrl
      sourceRepository = "https://github.com/dlvhdr/gh-dash.git"

  fetch:
    url: "https://github.com/dlvhdr/gh-dash/archive/refs/tags/v4.25.2.tar.gz"
    sha256: "4da2286f02fb513ad06f0fdae70d146933f03718165160318f4f31192efee40d"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.25.8`: a minimum toolchain, not a preference.
    "go >=1.25.8"

  config:
    discard

  executable `gh-dash`:
    discard

  build:
    setCurrentOwningPackageOverride("ghDashSource")
    try:
      let pkg = go_package(
        binaryName = "gh-dash",
        # The main package is the module root (`gh-dash.go`).
        mainPackage = ".",
        ldflags = GhDashLdflags,
      )
      discard pkg.executable("gh-dash")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
