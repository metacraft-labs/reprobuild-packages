## `reflex` from source: reflex, which runs a command when files that match
## a pattern change.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## `repro build` with Go 1.26.10 from go.dev's release archive, then
## `reflex` without arguments, which exits 1 with its usage error, and a
## watch run (`reflex -r` on a scratch directory), which re-ran its command
## on each of two writes to a watched file.
##
## ## What the version pins
##
## 0.3.2, upstream's latest stable release (2026-02-26) and the version
## `packages/interfaces/reflex` fetches as a release binary: this recipe is
## another realization of that package, not a second package.
##
## The source is GitHub's tag archive for v0.3.2 (tag commit
## f08e68ffc2c87dd13913947c29608f109d282514). Upstream publishes no checksum
## for it. The SHA-256 below was computed over bytes downloaded here: the
## tag fetched with git and archived with `git archive` and `gzip -n`, which
## reproduces GitHub's archive byte for byte (GitHub's archive endpoint did
## not answer from the machine that computed it). Homebrew records the same
## SHA-256 for the GitHub URL.
##
## ## How it builds
##
## The Go module is `github.com/cespare/reflex`, with its main package at
## the module root; `go.mod` says `go 1.24.0`. cgo is off, as in upstream's
## release build, so the executable is static. reflex has no version flag
## and no version variable, so there is nothing to stamp.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/re/reflex/package.nix` (0.3.2) builds the module
## root with ldflags `-s -w`, and so does this recipe. Nixpkgs also runs
## upstream's tests in its check phase; `go_package` has no test step, so
## they do not run here. Spack has no package for this tool. Neither exposes an override flag or a variant, so the
## recipe declares no options.
##
## reflex runs the watched command directly, under a pseudo-terminal, and
## needs nothing else at run time.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ReflexVersion* = "0.3.2"
  ReflexSourceRepository* = "https://github.com/cespare/reflex"
  ReflexSourceUrl* = ReflexSourceRepository & "/archive/refs/tags/v" &
    ReflexVersion & ".tar.gz"
  ReflexSourceSha256* =
    "62603db35a51fddf8a3ae9b1f4d9a8372ebec2a4523be16e3261bc8f9cfba3e5"
  ReflexMainPackage* = "."
  ReflexLdflags* = "-s -w"
  ReflexNativeBuildDeps* = [
    "go >=1.24",
  ]

package reflexSource:
  versions:
    "0.3.2":
      sourceRevision = "v" & ReflexVersion
      sourceUrl = ReflexSourceUrl
      sourceRepository = ReflexSourceRepository

  fetch:
    url: ReflexSourceUrl
    sha256: ReflexSourceSha256
    # A GitHub tag archive wraps its tree in one `reflex-<version>`
    # directory; one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.24"

  config:
    discard

  executable reflex:
    discard

  build:
    setCurrentOwningPackageOverride("reflexSource")
    try:
      let pkg = go_package(
        binaryName = "reflex",
        mainPackage = ReflexMainPackage,
        ldflags = ReflexLdflags,
      )
      discard pkg.executable("reflex")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
