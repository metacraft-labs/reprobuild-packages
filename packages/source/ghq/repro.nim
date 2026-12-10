## `ghq` from source: remote repository clones, organised by host and path.
##
## ghq clones a repository to `<root>/<host>/<owner>/<repo>` (`ghq get`),
## lists what is under the root (`ghq list`), and creates, removes and
## migrates entries. It runs `git` (or the other VCS a repository uses) from
## `PATH`. One command, the module root, and no cgo.
##
## ## What the version pins, and why not the newest release
##
## 1.11.2, tag `v1.11.2` (commit `b9273dd1…`). Upstream's newest release,
## 1.12.0, adds `toolchain go1.27.3` to `go.mod`; the catalog's newest Go is
## 1.26.10, and a Go older than a module's `toolchain` line downloads that
## toolchain by itself (`GOTOOLCHAIN=auto` in go.dev's builds), so 1.12.0
## would build with a compiler the recipe does not declare. 1.11.2 is the
## newest release whose `go.mod` (`go 1.26.0`, no `toolchain` line) the
## catalog's Go satisfies. Moving to 1.12 waits on a Go 1.27 in the catalog,
## not on this recipe.
##
## The version is a constant in `main.go`; the build stamps only the
## revision, as upstream's `make build` does (`-s -w -X
## main.revision=<short commit>`), so `ghq --version` prints
## `ghq version 1.11.2 (rev:b9273dd)` rather than `(rev:HEAD)`.
##
## ## The source digest
##
## The fetch pins the GitHub tag archive, as every Go recipe here does.
## Upstream publishes no checksum for this archive (its release workflow
## lists SHA-1 sums of its binary zips only), and the archive host refused
## the session that wrote this recipe, so `GhqSourceSha256` was computed
## over bytes made from the tag's git objects, fetched with `git`, by the
## command GitHub's archives are made with:
## `git archive --format=tar --prefix=ghq-1.11.2/ v1.11.2 | gzip -cn`
## (git 2.43.0, gzip 1.12). That command gives back, byte for byte, the
## digests this catalog took from real downloads for `shfmt` 3.12.0 and
## `addlicense` 1.2.0. For this archive it gives the SHA-256 that Termux
## (`packages/ghq/build.sh`) and MacPorts (`sysutils/ghq`) record for the
## same URL, and the SHA-512 and size (68255 bytes) that Gentoo's GURU
## overlay records (`app-misc/ghq`). The fetch checks the digest, so a
## different archive is refused, never built.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`'s docstring).
##
## ## Prior art, and what this recipe does differently
##
## Nixpkgs (`pkgs/by-name/gh/ghq/package.nix`: 1.8.0 at the catalog's
## pinned revision, 1.12.0 on master) builds the module root, passes
## `-X=main.Version=${version}` (ghq has no such symbol, so it changes
## nothing) and installs the Bash, Fish and Zsh completions from `misc/`.
## Spack has no ghq package. Neither exposes a build option, so the recipe
## has none. The recipe stamps upstream's own revision variable instead of
## Nixpkgs' no-op flag, and does not install the completions: `go_package`
## installs commands only. Nixpkgs runs upstream's tests on master; this
## recipe, like the catalog's other Go recipes, does not.
##
## Built in the cloud sandbox (V2): `repro build --tool-provisioning=path
## packages/source/ghq`, with an engine built from the reprobuild revision
## `repro.lock` pins and go.dev's Go 1.26.10 (the catalog's pinned archive)
## on `PATH`. The archive host refused the sandbox, so the fetch read the
## archive described above from its scratch directory, and the recipe's
## sha256 check passed on it. The result is one static executable;
## `ghq --version` printed `ghq version 1.11.2 (rev:b9273dd)`, and
## `ghq list` with `GHQ_ROOT` set to an empty directory exited 0 and
## printed nothing.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GhqVersion* = "1.11.2"
  GhqCommit* = "b9273dd116d09b423073b83e7c0d82ef508d985a"
    ## The commit `refs/tags/v1.11.2` names.
  GhqSourceUrl* =
    "https://github.com/x-motemen/ghq/archive/refs/tags/v1.11.2.tar.gz"
  GhqSourceSha256* =
    "96b6bcb03976bf2dcec3630e654dc1519a126e9b4901e18c3489ceee69d49a58"
  GhqLdflags* = "-s -w -X main.revision=" & GhqCommit[0 ..< 7]
    ## Upstream's `make build` flags: `git rev-parse --short HEAD` of the tag.

package ghqSource:
  versions:
    "1.11.2":
      sourceRevision = "v" & GhqVersion
      sourceUrl = GhqSourceUrl
      sourceRepository = "https://github.com/x-motemen/ghq.git"

  fetch:
    url: "https://github.com/x-motemen/ghq/archive/refs/tags/v1.11.2.tar.gz"
    sha256: "96b6bcb03976bf2dcec3630e654dc1519a126e9b4901e18c3489ceee69d49a58"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum toolchain, not a preference.
    "go >=1.26"

  config:
    discard

  executable ghq:
    discard

  build:
    setCurrentOwningPackageOverride("ghqSource")
    try:
      let pkg = go_package(
        binaryName = "ghq",
        # The main package is the module root (`main.go`).
        mainPackage = ".",
        ldflags = GhqLdflags,
      )
      discard pkg.executable("ghq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
