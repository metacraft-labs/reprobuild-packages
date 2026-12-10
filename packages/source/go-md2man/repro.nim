## `go-md2man` from source: Markdown to roff man pages.
##
## Built in the cloud sandbox (V2): a path-mode build produced a static
## `go-md2man` that converted a Markdown page to roff, from a file and stdin.
##
## ## What the version pins
##
## 2.0.7, tag `v2.0.7` (commit 061b6c7cbecd6752049221aa15b7a05160796698),
## the latest release. Upstream publishes no checksums. The SHA-256 below was
## computed over a copy of the GitHub tag archive downloaded from the Gentoo
## and Alpine distfile mirrors (2026-12-10); both copies are byte-identical,
## Homebrew and Arch Linux record the same SHA-256 for this exact GitHub URL,
## and `git archive --prefix=go-md2man-2.0.7/ v2.0.7 | gzip -n` over the
## upstream tag reproduces the same bytes.
##
## ## Build shape
##
## A single Go module (`github.com/cpuguy83/go-md2man/v2`) whose main package
## is at the module root, so the default `mainPackage` applies. Its one
## dependency, `github.com/russross/blackfriday/v2`, is pure Go and pinned by
## the `go.sum` inside the archive. `cgo` stays off, as upstream's Makefile
## and Spack build it.
##
## The command has no version flag, so there is no version stamp to set.
## Spack links with `-s -w`; this recipe keeps the catalog's Go shape, which
## does not strip, like nixpkgs' `buildGoModule`.
##
## nixpkgs (`pkgs/by-name/go/go-md2man/package.nix`) exposes no override
## arguments and Spack's `go-md2man` declares no variants, so there is no
## option to mirror.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GoMd2manVersion* = "2.0.7"
  GoMd2manSourceUrl* =
    "https://github.com/cpuguy83/go-md2man/archive/refs/tags/v" &
    GoMd2manVersion & ".tar.gz"
  GoMd2manSourceSha256* =
    "ca3a5b57e2c01759f5a00ad2a578d034c5370fae9aa7a6c3af5648b2fc802a92"
  GoMd2manSourceRepository* = "https://github.com/cpuguy83/go-md2man.git"
  GoMd2manNativeBuildDeps* = ["go >=1.23"]

package goMd2manSource:
  versions:
    "2.0.7":
      sourceRevision = "v" & GoMd2manVersion
      sourceUrl = GoMd2manSourceUrl
      sourceRepository = GoMd2manSourceRepository

  fetch:
    url: GoMd2manSourceUrl
    sha256: GoMd2manSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `cgo` is off, so the Go toolchain is the whole build toolchain.
    "go >=1.23"

  config:
    discard

  executable `go-md2man`:
    discard

  build:
    setCurrentOwningPackageOverride("goMd2manSource")
    try:
      let pkg = go_package(binaryName = "go-md2man")
      discard pkg.executable("go-md2man")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
