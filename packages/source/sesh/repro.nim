## `sesh` from source: the smart tmux session manager (joshmedeski/sesh).
##
## sesh lists and connects tmux sessions, zoxide directories and configured
## projects from one picker. It is a cgo-free Go module whose command is the
## module root (`.`); `internal/benchchart` is a second `package main`, a
## development tool, and is not built. Built through the `from-source-go`
## shape, so the dependency closure is pinned by the `go.sum` inside the
## tarball and verified by `go mod download` (see `packages/source/shfmt`).
##
## ## What the version pins
##
## 2.36.0, the latest release (tag `v2.36.0`, commit `65bc1239`). Its
## `go.mod` says `go 1.26.0`, so the recipe asks the catalog's `go` for
## `>=1.26`; an older toolchain refuses the module. The `-X main.version`
## stamp is upstream's own (`.goreleaser.yaml`): without it `sesh --version`
## reports `dev`. `-s -w` follow nixpkgs' `ldflags`.
##
## ## Where the digest comes from
##
## The SHA-256 is of GitHub's tag archive. The archive endpoint did not
## answer from the sandbox this recipe was written in, so the bytes were
## rebuilt from the upstream tag (`git archive --format=tar
## --prefix=sesh-2.36.0/ v2.36.0 | gzip -n`) and their SHA-256 matches the
## one Homebrew publishes for this URL. Built in the cloud sandbox (V2):
## a `--tool-provisioning=path` build with Go 1.26.11; `sesh --version`
## reports 2.36.0 and `sesh list -t` lists a running tmux session.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/se/sesh`) builds the module with `buildGoModule`
## and the same `-s -w -X main.version` flags, with no patches and no
## optional features; it installs no man page or completions, and neither
## does this recipe. Spack has no sesh package.
##
## At run time sesh drives `tmux` and lists directories through `zoxide`,
## the two programs upstream's own packages depend on.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SeshVersion* = "2.36.0"
  SeshSourceSha256* =
    "ac614cd0ea6c73b984c06524c2c75add0e60dd9700a76b7b50c20ab0a5eee32a"

package seshSource:
  versions:
    "2.36.0":
      sourceRevision = "v" & SeshVersion
      sourceUrl = "https://github.com/joshmedeski/sesh/archive/refs/tags/v" &
        SeshVersion & ".tar.gz"
      sourceRepository = "https://github.com/joshmedeski/sesh.git"

  fetch:
    url: "https://github.com/joshmedeski/sesh/archive/refs/tags/v2.36.0.tar.gz"
    sha256: "ac614cd0ea6c73b984c06524c2c75add0e60dd9700a76b7b50c20ab0a5eee32a"
    # A GitHub tag archive wraps its tree in one `sesh-2.36.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. The
    # module's `go 1.26.0` line sets the floor.
    "go >=1.26"

  config:
    discard

  executable sesh:
    discard

  build:
    setCurrentOwningPackageOverride("seshSource")
    try:
      let pkg = go_package(
        binaryName = "sesh",
        mainPackage = ".",
        ldflags = "-s -w -X main.version=" & SeshVersion,
      )
      discard pkg.executable("sesh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "tmux"
    "zoxide"
