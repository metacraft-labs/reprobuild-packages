## `smug` from source: tmux session automation from YAML files
## (ivaaaan/smug).
##
## smug starts, stops and edits tmux sessions described by a YAML file per
## project. It is a cgo-free Go module, one flat `package main` at the
## module root, built through the `from-source-go` shape: the dependency
## closure (pflag and yaml.v3) is pinned by the `go.sum` inside the tarball
## and verified by `go mod download` (see `packages/source/shfmt`).
##
## ## What the version pins
##
## 0.3.19, the latest release (annotated tag `v0.3.19`, commit `8320fb4c`).
## Its `go.mod` says `go 1.26`, so the recipe asks the catalog's `go` for
## `>=1.26`. smug has no `--version` flag: the version is printed in the
## banner of `smug --help`, from `main.version`, which upstream's release
## build stamps through GoReleaser's default `-X main.version`. The flags
## below are nixpkgs' (`-s -w -X main.version=<version>`), so the banner
## reads `Version 0.3.19`.
##
## ## Where the digest comes from
##
## The SHA-256 is of GitHub's tag archive. The archive endpoint did not
## answer from the sandbox this recipe was written in, so the bytes were
## rebuilt from the upstream tag (`git archive --format=tar
## --prefix=smug-0.3.19/ v0.3.19 | gzip -n`) and their SHA-256 matches the
## one Homebrew publishes for this URL. Built in the cloud sandbox (V2):
## a `--tool-provisioning=path` build with Go 1.26.11; `smug` reports
## version 0.3.19 and `smug start --detach` starts a two-window session.
##
## ## Prior art, and what this recipe leaves out
##
## nixpkgs (`pkgs/by-name/sm/smug`) builds `subPackages = [ "." ]` with the
## same flags and no patches or optional features, then installs the man
## page (`man/man1/smug.1`) and the Bash and Fish completions
## (`completion/`). `go_package` publishes the command only, so this recipe
## does not install those three files yet. Spack has no smug package.
##
## At run time smug drives `tmux`; `smug start --worktree` also runs `git`,
## the one dependency upstream's own Linux packages declare.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SmugVersion* = "0.3.19"
  SmugSourceSha256* =
    "d1c43d84b5293cff1982437937367813f34cc1508d44da723b28649999147e3e"

package smugSource:
  versions:
    "0.3.19":
      sourceRevision = "v" & SmugVersion
      sourceUrl = "https://github.com/ivaaaan/smug/archive/refs/tags/v" &
        SmugVersion & ".tar.gz"
      sourceRepository = "https://github.com/ivaaaan/smug.git"

  fetch:
    url: "https://github.com/ivaaaan/smug/archive/refs/tags/v0.3.19.tar.gz"
    sha256: "d1c43d84b5293cff1982437937367813f34cc1508d44da723b28649999147e3e"
    # A GitHub tag archive wraps its tree in one `smug-0.3.19/` directory.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. The
    # module's `go 1.26` line sets the floor.
    "go >=1.26"

  config:
    discard

  executable smug:
    discard

  build:
    setCurrentOwningPackageOverride("smugSource")
    try:
      let pkg = go_package(
        binaryName = "smug",
        mainPackage = ".",
        ldflags = "-s -w -X main.version=" & SmugVersion,
      )
      discard pkg.executable("smug")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "tmux"
    "git"
