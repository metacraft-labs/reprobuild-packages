## `skate` from source: Charm's personal key-value store
## (charmbracelet/skate), as one static, pure-Go executable.
##
## ## What the version pins
##
## skate 1.1.0, the release `packages/interfaces/skate` realizes from
## upstream's binaries: an alternative realization of one package, not a
## second package.
##
## The source is upstream's own release source archive, `skate-1.1.0.tar.gz`
## from the GitHub release, which goreleaser cuts from the tag (commit
## `SkateCommit`). Its SHA-256 is the one upstream's `checksums.txt` for the
## release lists; the archive was downloaded and the digest recomputed to
## match (2026-12-10), and its files are the tag's tree byte for byte. The
## archive has no `<repo>-<version>` directory, so nothing is stripped.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10: a path-mode
## `repro build packages/source/skate` on x86_64 Linux with Go 1.26.11,
## and the build-output test beside this recipe ran the result.
##
## ## How it is built
##
## `go_package` with the main package at the module root and cgo off, as
## upstream's release build has it (`CGO_ENABLED=0`). The databases are
## Badger v4 stores, pure Go, kept under `$SKATE_STORE` or the user's data
## directory (`charm/kv`); nothing reaches the network.
##
## The ldflags are `-s -w` alone. Upstream's shared goreleaser
## configuration (charmbracelet/meta `goreleaser-simple.yaml`) also passes
## `-X main.Version`, `main.CommitSHA` and `main.CommitDate`, but 1.1.0 has
## none of those variables: its command line is built with
## `charmbracelet/fang`, which takes the version from the module's build
## information. That information carries the release only when the module
## is built as a dependency, as goreleaser builds it from the module proxy;
## built from this archive, `skate --version` prints
## `skate version unknown (built from source)` where the archive
## realization's binary prints `v1.1.0`. Stamping the release would take a
## patch to `main.go`, which this recipe does not carry (nixpkgs does not
## either).
##
## `go.mod` says `go 1.26.7`, a minimum toolchain, so `nativeBuildDeps`
## asks for at least that.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/sk/skate/package.nix`: `buildGoModule` with
## `proxyVendor = true`, `-s -w -X main.Version` (which names no variable
## in this release either) and the tests on. It exposes no override
## arguments or feature flags, so there is no option to mirror in
## `config:`. Spack has no skate package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SkateVersion* = "1.1.0"
  SkateCommit* = "42427dcc6e405bb1e4bfd46c2b5990e29bdda8a3"
    ## The commit `refs/tags/v1.1.0` names (2026-09-28T08:28:49Z).
  SkateSourceUrl* =
    "https://github.com/charmbracelet/skate/releases/download/v" &
    SkateVersion & "/skate-" & SkateVersion & ".tar.gz"
  SkateSourceSha256* =
    "faff45b7fc08ea8ab5402e685a06f822f01400b1ec6cc0cf7e2dbee1ddb789f8"
  SkateLdflags* = "-s -w"
    ## Upstream's `-X` stamps name no variable in 1.1.0; see above.

package skateSource:
  versions:
    "1.1.0":
      sourceRevision = "v" & SkateVersion
      sourceUrl = SkateSourceUrl
      sourceRepository = "https://github.com/charmbracelet/skate.git"

  fetch:
    url: SkateSourceUrl
    sha256: SkateSourceSha256
    # goreleaser's source archive holds the tree at its root, with no
    # `<repo>-<version>` directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    # `go 1.26.7` in `go.mod`.
    "go >=1.26.7"

  config:
    discard

  executable skate:
    discard

  build:
    setCurrentOwningPackageOverride("skateSource")
    try:
      let pkg = go_package(
        binaryName = "skate",
        mainPackage = ".",
        ldflags = SkateLdflags,
        cgo = false)
      discard pkg.executable("skate")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
