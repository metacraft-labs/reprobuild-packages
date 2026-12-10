## `yj` from source: converts between YAML, TOML, JSON and HCL.
##
## One command, pure Go, cgo off: the `from-source-go` shape as `shfmt`
## uses it.
##
## ## Source and digest
##
## 5.1.0, from the GitHub tag archive: upstream's releases carry binaries
## only. Upstream publishes no checksum for the tag archive. The SHA-256
## below was computed over bytes downloaded on 2026-12-10 from Void Linux's
## source mirror of this same archive
## (`https://sources.voidlinux.org/yj-5.1.0/v5.1.0.tar.gz`, 18,149 bytes),
## because GitHub's archive host did not answer from the machine the digest
## was taken on. It equals the checksum Void's `yj` template and Homebrew's
## `yj` formula record for the GitHub tag archive, and
## `git archive --format=tar --prefix=yj-5.1.0/ v5.1.0 | gzip -cn` over the
## upstream tag reproduces the same bytes.
##
## ## Build
##
## Module `github.com/sclevine/yj/v5` (`go 1.18`), main package at the
## module root. `yj -v` prints `v` followed by `main.Version`, which is
## `0.0.0` unless stamped; upstream's `build.sh` and Nixpkgs
## (`pkgs/by-name/yj/yj/package.nix`) both stamp it with `-X`, as this
## recipe does. Nixpkgs also passes `-s -w`; the catalog's Go recipes keep
## symbols, as `shfmt` does. Nixpkgs exposes no feature arguments and Spack
## has no package, so no options are mirrored. The closure is pinned by the
## tarball's `go.sum`, verified by `go mod download` (see `go_package`).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with Go 1.27.4 on 2026-12-10, whose `yj -v` reports `v5.1.0`. GitHub's
## archive host did not answer there, so the fetch step checked an archive
## placed from the mirror above against this digest instead of downloading
## it; the URL itself is still to be fetched once.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  YjVersion* = "5.1.0"
  YjSourceUrl* = "https://github.com/sclevine/yj/archive/refs/tags/v" &
    YjVersion & ".tar.gz"
  YjSourceSha256* =
    "9a3e9895181d1cbd436a1b02ccf47579afacd181c73f341e697a8fe74f74f99d"

package yjSource:
  versions:
    "5.1.0":
      sourceRevision = "v" & YjVersion
      sourceUrl = YjSourceUrl
      sourceRepository = "https://github.com/sclevine/yj.git"

  fetch:
    url: YjSourceUrl
    sha256: YjSourceSha256
    # The tag archive wraps its tree in `yj-5.1.0/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.18`; cgo is off, so no C compiler is
    # involved.
    "go >=1.18"

  config:
    discard

  executable yj:
    discard

  build:
    setCurrentOwningPackageOverride("yjSource")
    try:
      let pkg = go_package(
        binaryName = "yj",
        mainPackage = ".",
        # Without the stamp `yj -v` reports `v0.0.0`.
        ldflags = "-X main.Version=" & YjVersion,
      )
      discard pkg.executable("yj")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
