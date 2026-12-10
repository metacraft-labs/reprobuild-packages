## `fx` from source: the terminal JSON viewer and processor.
##
## `fx data.json` opens an interactive, collapsible view of a JSON document;
## given an expression (`fx data.json .a.b`) it prints the result and exits.
## A single pure-Go command with its main package at the module root.
##
## ## What the version pins
##
## fx 40.0.2, the latest release and the version the interface at
## `packages/interfaces/fx` fetches as release executables. Upstream tags
## have no leading `v`. `go.mod` declares `go 1.26.0`, which since Go 1.21 is
## a minimum toolchain, so the recipe asks for the catalog's Go 1.26 (the
## pinned nixpkgs' 1.25 cannot build it).
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `40.0.2` tag with `git archive` and
## `gzip -n` (the same bytes GitHub serves for the tag), and it matches the
## digest Homebrew-core records for the same archive URL.
##
## ## Prior art mirrored
##
## Nixpkgs (`pkgs/by-name/fx/fx/package.nix`) builds the root package with
## `-s` and no `-X`: the version is the hard-coded `const version` in
## `version.go`, so `fx --version` prints `40.0.2` with no stamp. It sets no
## build tags, cgo setting or patches and exposes no feature options;
## neither does this recipe. Nixpkgs also generates shell completions with
## `fx --comp`; this recipe publishes the command only. Spack has no fx
## package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Status: not built through `repro` (no V2 run yet). Outside the build
## graph, a plain `go build` of this source with this recipe's flags, cgo off
## and go.dev's Go 1.26.10 built it (2026-12-10): `fx --version` reported
## `40.0.2` and `fx <file> .a` printed the selected value; Go 1.25.4 refuses
## the module, as `go.mod` requires.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FxVersion* = "40.0.2"
  FxSourceSha256* =
    "1bfb6664c0adba8ff12618e7dd9334921f3c9e5e41c7724027c0949fce826347"

package fxSource:
  versions:
    "40.0.2":
      sourceRevision = FxVersion
      sourceUrl = "https://github.com/antonmedv/fx/archive/refs/tags/" &
        FxVersion & ".tar.gz"
      sourceRepository = "https://github.com/antonmedv/fx.git"

  fetch:
    url: "https://github.com/antonmedv/fx/archive/refs/tags/40.0.2.tar.gz"
    sha256: "1bfb6664c0adba8ff12618e7dd9334921f3c9e5e41c7724027c0949fce826347"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. cgo is off, so
    # Go is the whole toolchain.
    "go >=1.26"

  config:
    discard

  executable fx:
    discard

  build:
    setCurrentOwningPackageOverride("fxSource")
    try:
      let pkg = go_package(
        binaryName = "fx",
        mainPackage = ".",
        # nixpkgs' flags; the version needs no stamp.
        ldflags = "-s",
        cgo = false)
      discard pkg.executable("fx")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
