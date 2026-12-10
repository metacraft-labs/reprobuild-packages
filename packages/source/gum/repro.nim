## `gum` from source: Charm's tool for glamorous shell scripts
## (charmbracelet/gum), as one static, pure-Go executable.
##
## ## What the version pins
##
## gum 2.0.2, the release `packages/interfaces/gum` realizes from upstream's
## binaries: an alternative realization of one package, not a second
## package. 2.x moved the module to `charm.land/gum/v2`; the command line
## is the same `gum`.
##
## The source is upstream's own release source archive, `gum-2.0.2.tar.gz`
## from the GitHub release, which goreleaser cuts from the tag (commit
## `GumCommit`). Its SHA-256 is the one upstream's `checksums.txt` for the
## release lists; the archive was downloaded and the digest recomputed to
## match (2026-12-10), and its files are the tag's tree byte for byte. The
## archive has no `<repo>-<version>` directory, so nothing is stripped.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10: a path-mode
## `repro build packages/source/gum` on x86_64 Linux with Go 1.26.11,
## and the build-output test beside this recipe ran the result.
##
## ## How it is built
##
## `go_package` with the main package at the module root and cgo off, as
## upstream's release build has it (`CGO_ENABLED=0`). The ldflags are
## upstream's (charmbracelet/meta `goreleaser-full.yaml`): `-s -w`,
## `main.Version=v2.0.2` and `main.CommitSHA`, so `gum --version` prints
## `gum version v2.0.2 (879f048)`, what the archive realization prints.
## nixpkgs stamps the bare version and no commit; the recipe follows
## upstream so the two realizations of this package agree. Upstream also
## passes `-X main.CommitDate`, which names no variable in this release and
## is left out.
##
## `go.mod` says `go 1.26.7`, a minimum toolchain, so `nativeBuildDeps`
## asks for at least that.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/gu/gum/package.nix`: `buildGoModule` with
## `-s -w -X main.Version`, a static link when the host platform is static,
## and a `postInstall` that runs the built `gum` to write its man page
## (`gum man`) and Bash, Fish and Zsh completions (`gum completion <shell>`).
## It exposes no override arguments or feature flags, so there is no option
## to mirror in `config:`. The man page and completions are not produced
## here: `go_package` has no step that runs the built program, and the
## archive realization carries upstream's under `completions/` and
## `manpages/`. Spack has no gum package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GumVersion* = "2.0.2"
  GumCommit* = "879f048103adf0214b85943b52d8d65b08d772c5"
    ## The commit `refs/tags/v2.0.2` names (2026-09-24T08:27:49Z).
  GumSourceUrl* =
    "https://github.com/charmbracelet/gum/releases/download/v" &
    GumVersion & "/gum-" & GumVersion & ".tar.gz"
  GumSourceSha256* =
    "98e1699e827243a4372ae8bd53d23b01ab61fd8cfa805d92e5bf1902c944746e"
  GumLdflags* =
    "-s -w" &
    " -X main.Version=v" & GumVersion &
    " -X main.CommitSHA=" & GumCommit

package gumSource:
  versions:
    "2.0.2":
      sourceRevision = "v" & GumVersion
      sourceUrl = GumSourceUrl
      sourceRepository = "https://github.com/charmbracelet/gum.git"

  fetch:
    url: GumSourceUrl
    sha256: GumSourceSha256
    # goreleaser's source archive holds the tree at its root, with no
    # `<repo>-<version>` directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    # `go 1.26.7` in `go.mod`.
    "go >=1.26.7"

  config:
    discard

  executable gum:
    discard

  build:
    setCurrentOwningPackageOverride("gumSource")
    try:
      let pkg = go_package(
        binaryName = "gum",
        mainPackage = ".",
        ldflags = GumLdflags,
        cgo = false)
      discard pkg.executable("gum")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
