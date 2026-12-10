## blocky from source: a DNS proxy and ad-blocker for a local network.
##
## ## What the version pins
##
## 0.36.0, the newest release the catalog's Go can build. 0.37.0 and later
## declare `go 1.27.x` in `go.mod`, and the catalog's `go` stops at 1.26.10;
## moving this recipe to them waits on a Go 1.27 toolchain in the catalog.
## The release-binary arms in `packages/interfaces/blocky` do not wait:
## they fetch 0.38.0. Move this recipe to the newest release, and its
## `go` requirement with it, once the catalog's `go` carries 1.27.
##
## Upstream publishes checksums for its binary archives only, so the source
## fetch pins GitHub's tag archive. Its SHA-256 was computed over bytes
## produced here (the tag archived from a fresh clone, which reproduces
## GitHub's bytes). It matches the digest Homebrew's formula recorded for
## 0.36.0, and the size, BLAKE2b and SHA-512 in Gentoo GURU's
## `net-dns/blocky` Manifest for the same archive.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`, as for
## every recipe on the Go shape (see `packages/source/shfmt`). `go.mod` asks
## for Go 1.26.9, hence the range on `go`. Generated sources are committed
## upstream, so nothing is generated before the build.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/bl/blocky/package.nix`, at 0.38.0) builds the
## module root with `-s -w -X util.Version` and skips the tests, which need
## the network. This recipe stamps the version as upstream's release does
## (`v0.36.0`) and the build time as the commit time, so `blocky version`
## prints fixed values. The architecture stamp is left out: it would have
## to name the target, and an unstamped build prints `undefined` there.
## Spack has no package for it.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10, with a
## path-mode `repro build` of this recipe. `blocky version` printed
## `Version: v0.36.0`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BlockyVersion* = "0.36.0"
  ## The commit time (2026-11-09T20:12:12Z) in the format upstream's build
  ## stamps. A fixed value keeps the binary reproducible.
  BlockyBuildTime* = "20261109-201212"
  BlockySourceUrl* =
    "https://github.com/0xERR0R/blocky/archive/refs/tags/v" & BlockyVersion &
      ".tar.gz"
  BlockySourceHash* =
    "98b613b88c2b960b091ebfa7c3622a325e47528da6c636d313efdf183a8bd254"
  BlockyLdflags* = "-s -w" &
    " -X github.com/0xERR0R/blocky/util.Version=v" & BlockyVersion &
    " -X github.com/0xERR0R/blocky/util.BuildTime=" & BlockyBuildTime

package blockySource:
  versions:
    "0.36.0":
      sourceRevision = "v" & BlockyVersion
      sourceUrl = BlockySourceUrl
      sourceRepository = "https://github.com/0xERR0R/blocky.git"

  fetch:
    url: "https://github.com/0xERR0R/blocky/archive/refs/tags/v0.36.0.tar.gz"
    sha256: "98b613b88c2b960b091ebfa7c3622a325e47528da6c636d313efdf183a8bd254"
    # A GitHub tag archive wraps its tree in one `blocky-0.36.0` directory,
    # so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.9"

  config:
    discard

  executable blocky:
    discard

  build:
    setCurrentOwningPackageOverride("blockySource")
    try:
      let pkg = go_package(
        binaryName = "blocky",
        # The module's main package is its root; `tools/` holds upstream's
        # schema generator, which is not what this package publishes.
        mainPackage = ".",
        ldflags = BlockyLdflags,
      )
      discard pkg.executable("blocky")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
