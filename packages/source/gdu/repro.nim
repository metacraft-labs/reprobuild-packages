## `gdu` from source: a fast disk usage analyzer, a friendlier `du`.
##
## `gdu <dir>` opens an interactive tree of a directory's disk usage;
## `gdu --non-interactive <dir>` prints it and exits. One pure-Go command,
## built from `./cmd/gdu` of the `github.com/dundee/gdu/v6` module. Its
## optional web UI is embedded from the committed `internal/webui/dist`, so
## no JavaScript toolchain is involved.
##
## ## What the version pins
##
## gdu v6.0.0, the latest release and the version the interface at
## `packages/interfaces/gdu` fetches as release archives. `go.mod` declares
## `go 1.26.0`, which since Go 1.21 is a minimum toolchain, so the recipe
## asks for the catalog's Go 1.26 (the pinned nixpkgs' 1.25 cannot build
## it).
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v6.0.0` tag with `git archive` and
## `gzip -n` (the same bytes GitHub serves for the tag), and it matches the
## digest Homebrew-core records for the same archive URL. Upstream also
## publishes a vendored source tarball (`gdu-6.0.0.tgz`); the tag archive is
## used instead so the closure is pinned the way every Go recipe here pins
## it.
##
## ## Prior art mirrored
##
## Upstream's Makefile, Homebrew and nixpkgs
## (`pkgs/by-name/gd/gdu/package.nix`) all build `./cmd/gdu` with cgo off,
## `-s -w` and `-X github.com/dundee/gdu/v6/build.Version`. The stamp here is
## `v6.0.0`, as upstream's Makefile (`git describe --tags`) and Homebrew
## stamp it, so this build and the release binary report the same
## `Version:` line; nixpkgs drops the `v`. `build.Time` and `build.User` are
## left unset (they would make the output depend on when and by whom it was
## built), and `build.SelfUpdate` stays `false`, as in every distribution
## build: a store path must not replace itself. Upstream's release builds
## also pass `-pgo=default.pgo`; nixpkgs does not, and neither does this
## recipe. None sets build tags or patches, and nixpkgs exposes no feature
## options. Nixpkgs installs the committed `gdu.1`; this recipe publishes the
## command only. Spack has no gdu package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Status: not built through `repro` (no V2 run yet). Outside the build
## graph, a plain `go build` of this source with this recipe's flags, cgo off
## and go.dev's Go 1.26.10 built it (2026-12-10): `gdu --version` reported
## `Version: v6.0.0` and `gdu --non-interactive` listed a directory; Go
## 1.25.4 refuses the module, as `go.mod` requires.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GduVersion* = "6.0.0"
  GduSourceSha256* =
    "ab421e606b95e22b92ad281259cc36a106c6daf315210543a0ac16e720c6f448"
  GduBuildPackage = "github.com/dundee/gdu/v6/build"
    ## Where upstream's `Version`, `Time`, `User` and `SelfUpdate` live.

package gduSource:
  versions:
    "6.0.0":
      sourceRevision = "v" & GduVersion
      sourceUrl = "https://github.com/dundee/gdu/archive/refs/tags/v" &
        GduVersion & ".tar.gz"
      sourceRepository = "https://github.com/dundee/gdu.git"

  fetch:
    url: "https://github.com/dundee/gdu/archive/refs/tags/v6.0.0.tar.gz"
    sha256: "ab421e606b95e22b92ad281259cc36a106c6daf315210543a0ac16e720c6f448"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. cgo is off, so
    # Go is the whole toolchain.
    "go >=1.26"

  config:
    discard

  executable gdu:
    discard

  build:
    setCurrentOwningPackageOverride("gduSource")
    try:
      let pkg = go_package(
        binaryName = "gdu",
        mainPackage = "./cmd/gdu",
        ldflags = "-s -w -X " & GduBuildPackage & ".Version=v" & GduVersion,
        cgo = false)
      discard pkg.executable("gdu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
