## `git-bug` from source: distributed, offline-first issue tracking stored
## in the repository's own git objects.
##
## git-bug keeps bugs, comments and labels as git objects under `refs/bugs/`,
## so they are pushed and pulled with the code. It is used as `git bug` (git
## runs `git-<name>` from `PATH`) and has a terminal UI (`git bug termui`)
## and bridges to GitHub, GitLab and Jira. One command, the module root, and
## no cgo.
##
## ## What the version pins
##
## 0.12.0, tag `v0.12.0` (commit `4ea4534b…`), upstream's latest release.
## The version is `main.version`, set only at link time. The recipe stamps
## `v0.12.0` with `-s -w`, the flags of upstream's release build
## (`.goreleaser.yaml`), so `git-bug version` prints `git-bug v0.12.0`
## followed by the Go version, OS and architecture. Note the subcommand:
## `git-bug --version` is not a flag the program accepts.
##
## `go.mod` says `go 1.26.0`: a minimum toolchain, so the recipe asks for Go
## 1.26.
##
## ## The web UI is not built
##
## `git bug webui` serves a browser UI whose assets `pnpm run build` writes
## to `webui/dist`. That directory is not in the repository or in the tag
## archive, and the embed that reads it compiles only under the `webui`
## build tag (`webui/assets.go`); without the tag, `webui/assets_stub.go`
## leaves it empty and `git bug webui` says the binary was built without
## the web UI. Upstream's release build and Nixpkgs master build the UI with
## pnpm and Node and pass `-tags webui`; Homebrew, MacPorts and openSUSE
## build without it, as this recipe does. Building it here would need the
## UI's pnpm dependency closure pinned in this catalog, which no generator
## here produces yet (`tools/npm_closure_manifest.nim` reads npm's
## `package-lock.json`, and the UI is locked with `pnpm-lock.yaml`). Every
## other command, the terminal UI included, is unaffected.
##
## ## The source digest
##
## The fetch pins the GitHub tag archive, as every Go recipe here does.
## Upstream publishes checksums for its release binaries, not for this
## archive, and the archive host refused the session that wrote this
## recipe. `GitBugSourceSha256` was computed over the same archive
## downloaded from two mirrors that carry it unmodified, Gentoo's distfiles
## (`distfiles.gentoo.org/distfiles/8a/git-bug-0.12.0.tar.gz`) and
## openSUSE's build service (`openSUSE:Factory/git-bug`). Both copies are
## byte-identical to `git archive --format=tar --prefix=git-bug-0.12.0/
## v0.12.0 | gzip -cn` of the tag's git objects (git 2.43.0, gzip 1.12),
## and the digest equals the SHA-256 Homebrew (`formula/git-bug`) and
## MacPorts (`devel/git-bug`) record for this URL. The fetch checks the
## digest, so a different archive is refused, never built.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`'s docstring).
##
## ## Prior art, and what this recipe does differently
##
## Nixpkgs (`pkgs/by-name/gi/git-bug/package.nix`: 0.10.1 at the catalog's
## pinned revision, 0.12.0 on master) builds the module root with
## `-X main.version=${version}` (the program adds the `v`), builds the web UI
## as described above, and installs the committed shell completions
## (`misc/completion/`) and man pages (`doc/man/`). Spack has no git-bug
## package. Neither exposes a build option, so the recipe has none.
## `go_package` installs commands only, so the completions and man pages are
## not installed here. Nixpkgs master runs upstream's tests (skipping the
## ones that need the network); this recipe, like the catalog's other Go
## recipes, does not.
##
## Built in the cloud sandbox (V2): `repro build --tool-provisioning=path
## packages/source/git-bug`, with an engine built from the reprobuild revision
## `repro.lock` pins and go.dev's Go 1.26.10 (the catalog's pinned archive)
## on `PATH`. The archive host refused the sandbox, so the fetch read the
## archive described above from its scratch directory, and the recipe's
## sha256 check passed on it. The result is one static executable;
## `git-bug version` printed `git-bug v0.12.0 go1.26.10 linux amd64`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitBugVersion* = "0.12.0"
  GitBugCommit* = "4ea4534b3a2ef956aa385eb98bb5646df180a5f3"
    ## The commit `refs/tags/v0.12.0` names.
  GitBugSourceUrl* =
    "https://github.com/git-bug/git-bug/archive/refs/tags/v0.12.0.tar.gz"
  GitBugSourceSha256* =
    "d02f75b5ca4a6ab7d8cd0bf028cee8f090ccd7f07854b5edeb4953957b75e39a"
  GitBugLdflags* = "-s -w -X main.version=v" & GitBugVersion
  GitBugTags*: seq[string] = @[]
    ## No `webui`: see "The web UI is not built" above.

package gitBugSource:
  versions:
    "0.12.0":
      sourceRevision = "v" & GitBugVersion
      sourceUrl = GitBugSourceUrl
      sourceRepository = "https://github.com/git-bug/git-bug.git"

  fetch:
    url: "https://github.com/git-bug/git-bug/archive/refs/tags/v0.12.0.tar.gz"
    sha256: "d02f75b5ca4a6ab7d8cd0bf028cee8f090ccd7f07854b5edeb4953957b75e39a"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum toolchain, not a preference.
    "go >=1.26"

  config:
    discard

  executable `git-bug`:
    discard

  build:
    setCurrentOwningPackageOverride("gitBugSource")
    try:
      let pkg = go_package(
        binaryName = "git-bug",
        # The main package is the module root (`main.go`, `version.go`).
        mainPackage = ".",
        ldflags = GitBugLdflags,
        tags = GitBugTags,
      )
      discard pkg.executable("git-bug")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
