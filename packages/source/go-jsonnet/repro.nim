## `go-jsonnet` from source: the Go implementation of Jsonnet, its four
## commands built from one module as pure-Go, statically linked executables.
##
## ## What the version pins
##
## 0.22.0, the version `packages/interfaces/go-jsonnet` fetches as release
## archives: an alternative realization of one package, not a second
## package.
##
## The source is `go-jsonnet-v0.22.0.tar.gz`, the source archive upstream's
## release workflow attaches to the release (`git archive` of the tag under a
## `go-jsonnet-v0.22.0/` prefix; the `v` is part of the directory name).
## Upstream publishes no checksum for it: the release's `checksums.txt`
## covers the binary archives only. The SHA-256 below was computed over the
## bytes downloaded from this URL on 2026-12-10; it equals the one the AUR's
## `go-jsonnet` PKGBUILD publishes for the same asset, and the archive's tree
## is identical to the tag `v0.22.0` (commit 567b61ac4a6c).
##
## `go.mod` says `go 1.24.5`, a minimum toolchain. The version is a constant
## in `vm.go`, so the build stamps nothing: `jsonnet --version` prints
## `Jsonnet commandline interpreter (Go implementation) v0.22.0` and
## `jsonnetfmt --version` prints `Jsonnet reformatter v0.22.0`.
##
## ## Which commands, and from what prior art
##
## nixpkgs (`pkgs/by-name/go/go-jsonnet/package.nix` at nixpkgs master
## c74babbe8f52, version 0.22.0) builds `subPackages = [ "cmd/jsonnet*" ]`,
## that is `jsonnet`, `jsonnetfmt`, `jsonnet-lint` and `jsonnet-deps`, with
## `ldflags = [ "-s" "-w" ]`, and exposes no override options. Upstream's
## release (`.goreleaser.yml`) builds the same four with cgo off and
## goreleaser's default ldflags: `-s -w`, and `-X main.*` stamps that name
## variables no command declares. This recipe builds the same four the same
## way, in one build edge (`go_package`'s `extraBinaries`), so the module
## closure is downloaded and verified once.
## Spack has no go-jsonnet package (its `jsonnet` is the C++
## implementation).
##
## Neither cgo nor the `cpp-jsonnet` submodule is needed: only the
## `c-bindings` package uses cgo and no command imports it, and the standard
## library's AST is committed as `astgen/stdast.go`. The archive's
## `cpp-jsonnet/` directory is empty, as in every tag archive.
##
## ## Build status
##
## Built in the cloud sandbox (V2) on 2026-12-10: a path-mode `repro build`
## of this directory with Go 1.27.4 downloaded the release's source archive
## and produced all four commands, static and stripped. `jsonnet` and
## `jsonnetfmt` report v0.22.0; `jsonnet` evaluates an expression and turns
## a CSV file into JSON and back byte for byte; `jsonnetfmt` formats a file;
## `jsonnet-lint` and `jsonnet-deps` run on a two-file project. The
## contract test beside this file checks the pins, the toolchain floor and
## the flags.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GoJsonnetVersion* = "0.22.0"
  GoJsonnetCommit* = "567b61ac4a6c23546a62d79324bb4aaed6bdc941"
    ## The commit the `v0.22.0` tag names; recorded for review only.
  GoJsonnetSourceUrl* =
    "https://github.com/google/go-jsonnet/releases/download/v" &
    GoJsonnetVersion & "/go-jsonnet-v" & GoJsonnetVersion & ".tar.gz"
  GoJsonnetSourceSha256* =
    "aa5950b15fcd6b5add8a6aafb0aaaaee495071742f3abc6825e78aa8f5faa4dc"
  GoJsonnetMainBinary* = ("jsonnet", "./cmd/jsonnet")
  GoJsonnetExtraBinaries* = @[
    ("jsonnetfmt", "./cmd/jsonnetfmt"),
    ("jsonnet-lint", "./cmd/jsonnet-lint"),
    ("jsonnet-deps", "./cmd/jsonnet-deps"),
  ]
  GoJsonnetLdflags* = "-s -w"
    ## nixpkgs' and upstream's release flags: no symbol table, no DWARF.

package goJsonnetSource:
  versions:
    "0.22.0":
      sourceRevision = "v" & GoJsonnetVersion
      sourceUrl = GoJsonnetSourceUrl
      sourceRepository = "https://github.com/google/go-jsonnet.git"

  fetch:
    url: "https://github.com/google/go-jsonnet/releases/download/v0.22.0/go-jsonnet-v0.22.0.tar.gz"
    sha256: "aa5950b15fcd6b5add8a6aafb0aaaaee495071742f3abc6825e78aa8f5faa4dc"
    # The archive wraps its tree in one `go-jsonnet-v0.22.0/` directory, so
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go 1.24.5` in go.mod is a minimum toolchain. cgo is off, so Go is
    # the whole toolchain.
    "go >=1.24.5"

  config:
    discard

  executable jsonnet:
    discard
  executable jsonnetfmt:
    discard
  executable `jsonnet-lint`:
    discard
  executable `jsonnet-deps`:
    discard

  build:
    setCurrentOwningPackageOverride("goJsonnetSource")
    try:
      let pkg = go_package(
        binaryName = GoJsonnetMainBinary[0],
        mainPackage = GoJsonnetMainBinary[1],
        extraBinaries = GoJsonnetExtraBinaries,
        ldflags = GoJsonnetLdflags,
      )
      discard pkg.executable(GoJsonnetMainBinary[0])
      for (name, _) in GoJsonnetExtraBinaries:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
