## `mage` from source: Mage, a make-like build tool whose targets are Go
## functions.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10: a path-mode
## `repro build` with Go 1.23.4 from go.dev's release archive, then
## `mage -version` (`Mage Build Tool (devel)`, as described below), and
## `mage -l` and `mage hello` on a sample magefile (Go 1.26.10 on `PATH`).
##
## ## What the version pins
##
## 1.17.2, upstream's latest stable release (2026-04-23) and the version
## `packages/interfaces/mage` fetches as a release binary: this recipe is
## another realization of that package, not a second package.
##
## The source is GitHub's tag archive for v1.17.2 (tag commit
## 0953947c1673fd745a51c032aadeb3c63f9f3368). Upstream publishes no checksum
## for it. The SHA-256 below was computed over bytes downloaded here: the
## tag fetched with git and archived with `git archive` and `gzip -n`, which
## reproduces GitHub's archive byte for byte (GitHub's archive endpoint did
## not answer from the machine that computed it). FreeBSD's ports and
## MacPorts record the same SHA-256 and size for the GitHub URL.
##
## ## How it builds
##
## The Go module is `github.com/magefile/mage`, with its main package at
## the module root and no dependencies at all (`go.sum` is empty); `go.mod`
## says `go 1.18`. cgo is off, as in upstream's release build, so the
## executable is static.
##
## `mage -version` reads the version, commit and date from the Go build
## information only. A build from a source tree has none of them, so this
## build reports `Mage Build Tool (devel)`, as the Nixpkgs one does.
## Upstream's release binary reports v1.17.2 because goreleaser builds it
## from a git checkout.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/ma/mage/package.nix` (1.17.2) builds the module
## root with `-X` flags for `mage.commitHash`, `mage.gitTag` and
## `mage.timestamp`. At this release those three are local variables of
## `doVersion` rather than package variables, so the linker has nothing to
## set and the flags change nothing; this recipe does not pass them. It
## passes `-s -w`, upstream's release flags, which leave out the symbol
## table and DWARF data the way the Nixpkgs build's strip phase does. Spack
## has no package for this tool. Neither exposes an override flag or a
## variant, so the recipe declares no options.
##
## Mage compiles each magefile with the `go` it finds on PATH, so running
## targets needs Go. Homebrew and Alpine declare `go` as a runtime
## dependency of mage; Nixpkgs does not, and neither does this recipe, so a
## consumer that runs magefiles names `go` itself.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MageVersion* = "1.17.2"
  MageSourceRepository* = "https://github.com/magefile/mage"
  MageSourceUrl* = MageSourceRepository & "/archive/refs/tags/v" &
    MageVersion & ".tar.gz"
  MageSourceSha256* =
    "af594292c863a7c0bfe93c35a33a1c441a2dca24c5ade552a96caacf5015efcc"
  MageMainPackage* = "."
  MageLdflags* = "-s -w"
  MageNativeBuildDeps* = [
    "go >=1.18",
  ]

package mageSource:
  versions:
    "1.17.2":
      sourceRevision = "v" & MageVersion
      sourceUrl = MageSourceUrl
      sourceRepository = MageSourceRepository

  fetch:
    url: MageSourceUrl
    sha256: MageSourceSha256
    # A GitHub tag archive wraps its tree in one `mage-<version>`
    # directory; one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.18"

  config:
    discard

  executable mage:
    discard

  build:
    setCurrentOwningPackageOverride("mageSource")
    try:
      let pkg = go_package(
        binaryName = "mage",
        mainPackage = MageMainPackage,
        ldflags = MageLdflags,
      )
      discard pkg.executable("mage")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
