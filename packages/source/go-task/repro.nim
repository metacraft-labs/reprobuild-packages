## `go-task` from source: Task, the task runner that reads a `Taskfile.yml`.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## `repro build` with Go 1.26.10 from go.dev's release archive, then
## `task --version` (`3.55.0`) and a sample Taskfile.
##
## ## What the version pins
##
## 3.55.0, upstream's latest stable release (2026-12-01) and the version
## `packages/interfaces/go-task` fetches as a release binary: this recipe is
## another realization of that package, not a second package.
##
## The source is GitHub's tag archive for v3.55.0 (tag commit
## 19bf8757e1f557c36fe074eb947b44d443af3016). Upstream publishes no checksum
## for it. The SHA-256 below was computed over bytes downloaded here: the
## tag fetched with git and archived with `git archive` and `gzip -n`, which
## reproduces GitHub's archive byte for byte (GitHub's archive endpoint did
## not answer from the machine that computed it). Homebrew, MacPorts and
## conda-forge record the same SHA-256 for the GitHub URL.
##
## ## How it builds
##
## The Go module is `github.com/go-task/task/v3`, and the command is the
## package at `./cmd/task`. `go.mod` says `go 1.26.8`, so an older
## toolchain would try to download a newer one; the `go` range below starts
## there. Every dependency is pinned by the `go.sum` in the tarball and
## fetched by the constructor's `go mod download` step. cgo is off, as in
## upstream's release build, so the executable is static.
##
## `task --version` prints `internal/version.version`, which embeds the
## source tree's `version.txt` (`3.55.0`). The `-X` flag below is the
## override upstream documents for that variable, and the one Nixpkgs
## passes; for this release it sets the value the embedded file already
## holds.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/go/go-task/package.nix` (3.53.1) builds
## `cmd/task` with `CGO_ENABLED = 0` and ldflags `-s -w
## -X=github.com/go-task/task/v3/internal/version.version=${version}`. This
## recipe passes the same flags. Nixpkgs also links `go-task` to `task` and
## generates shell completions after the install; `go_package` installs the
## built executable only, so this recipe publishes `task` alone, the name
## upstream installs. Spack has no package for this tool (its `task` is
## Taskwarrior). Neither exposes an override flag or a variant, so the recipe
## declares no options.
##
## Running Taskfiles needs nothing else: commands run in the shell
## interpreter built into the binary. `git` is needed only for remote
## Taskfiles fetched over git, so it is not a runtime dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GoTaskVersion* = "3.55.0"
  GoTaskSourceRepository* = "https://github.com/go-task/task"
  GoTaskSourceUrl* = GoTaskSourceRepository & "/archive/refs/tags/v" &
    GoTaskVersion & ".tar.gz"
  GoTaskSourceSha256* =
    "46dd88f70bfb2bb5592a535c3dc59a8f05c7422ef26ccc17b59bef758b16633b"
  GoTaskMainPackage* = "./cmd/task"
  GoTaskLdflags* = "-s -w " &
    "-X github.com/go-task/task/v3/internal/version.version=" & GoTaskVersion
  GoTaskNativeBuildDeps* = [
    "go >=1.26.8",
  ]

package goTaskSource:
  versions:
    "3.55.0":
      sourceRevision = "v" & GoTaskVersion
      sourceUrl = GoTaskSourceUrl
      sourceRepository = GoTaskSourceRepository

  fetch:
    url: GoTaskSourceUrl
    sha256: GoTaskSourceSha256
    # A GitHub tag archive wraps its tree in one `task-<version>`
    # directory; one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.8"

  config:
    discard

  executable task:
    discard

  build:
    setCurrentOwningPackageOverride("goTaskSource")
    try:
      let pkg = go_package(
        binaryName = "task",
        mainPackage = GoTaskMainPackage,
        ldflags = GoTaskLdflags,
      )
      discard pkg.executable("task")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
