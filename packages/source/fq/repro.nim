## `fq` from source: jq for binary formats.
##
## fq decodes binary files and streams (media containers, executables,
## network captures, archives and many more formats) and queries them with
## jq's language. One command, pure Go, cgo off: the `from-source-go` shape
## as `shfmt` uses it.
##
## ## Source and digest
##
## 0.18.0, from the GitHub tag archive: upstream's releases carry binaries
## only. Upstream publishes no checksum for the tag archive. The SHA-256
## below was computed over bytes downloaded on 2026-12-10 from MacPorts'
## distfiles mirror of this same archive
## (`https://distfiles.macports.org/go/fq-0.18.0.tar.gz`, 18,139,145
## bytes), because GitHub's archive host did not answer from the machine
## the digest was taken on. It equals the SHA-256 and size MacPorts' `fq`
## Portfile records for the GitHub tag archive, and
## `git archive --format=tar --prefix=fq-0.18.0/ v0.18.0 | gzip -cn` over
## the upstream tag reproduces the same bytes.
##
## ## Build
##
## Module `github.com/wader/fq` (`go 1.25.0`), main package at the module
## root. The version is a constant in `fq.go`, so no `-X` stamp is needed:
## the `-X main.version` Nixpkgs passes cannot set a constant, and the
## `main.commit`, `main.date` and `main.builtBy` upstream's release config
## stamps do not exist in 0.18.0. The closure is pinned by the tarball's
## `go.sum`, verified by `go mod download` (see `go_package`).
##
## Nixpkgs (`pkgs/by-name/fq/fq/package.nix`) builds the same module with
## `-s -w` and installs `doc/fq.1`. Neither is mirrored: the catalog's Go
## recipes keep symbols, as `shfmt` does, and `go_package` stages the
## executable only. Nixpkgs exposes no feature arguments and Spack has no
## package, so no options are mirrored.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with Go 1.27.4 on 2026-12-10, whose `fq --version` reports `0.18.0`.
## GitHub's archive host did not answer there, so the fetch step checked an
## archive placed from the mirror above against this digest instead of
## downloading it; the URL itself is still to be fetched once.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FqVersion* = "0.18.0"
  FqSourceUrl* = "https://github.com/wader/fq/archive/refs/tags/v" &
    FqVersion & ".tar.gz"
  FqSourceSha256* =
    "2580de6fb21281a262f99f24d585a925cef71f158c2b24a34125e1b29bc612ef"

package fqSource:
  versions:
    "0.18.0":
      sourceRevision = "v" & FqVersion
      sourceUrl = FqSourceUrl
      sourceRepository = "https://github.com/wader/fq.git"

  fetch:
    url: FqSourceUrl
    sha256: FqSourceSha256
    # The tag archive wraps its tree in `fq-0.18.0/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.25.0`, a minimum toolchain since Go 1.21.
    # cgo is off, so no C compiler is involved.
    "go >=1.25"

  config:
    discard

  executable fq:
    discard

  build:
    setCurrentOwningPackageOverride("fqSource")
    try:
      let pkg = go_package(
        binaryName = "fq",
        mainPackage = ".",
      )
      discard pkg.executable("fq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
