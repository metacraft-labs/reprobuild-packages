## `xq` from source: sibprogrammer/xq, the XML and HTML beautifier and
## content extractor, through the `from-source-go` shape.
##
## ## What the version pins, and where the digest comes from
##
## 1.5.1, upstream's newest release and the version
## `packages/interfaces/xq` fetches as release archives -- an alternative
## realization of one package, not a second package. The source is the
## GitHub tag archive; upstream publishes checksums for its binary archives
## only, so the fetch pins the tag archive by the SHA-256 Homebrew records
## for the same URL.
##
## The network this recipe was written from refused GitHub archive
## downloads, so the digest was checked without downloading the URL: the
## archive was rebuilt from the upstream tag with `git archive` (the same
## command reproduces the digest this catalog records for shfmt's 3.12.0
## tag archive byte for byte), and the rebuilt archive has this digest.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this
## recipe from that rebuilt archive, which the fetch step verified against
## the digest below, then `xq --version` and queries over fixture pages.
##
## ## Toolchain
##
## `go.mod` says `go 1.26.1`, which since Go 1.21 is a minimum toolchain,
## not just a language version (https://go.dev/doc/toolchain), so the
## recipe asks for it. The catalog's `go` realizes 1.26 on Linux.
##
## ## Prior art, and what this recipe mirrors
##
## nixpkgs (`pkgs/by-name/xq/xq-xml`, 1.5.1) builds the module root and
## links with `-s -w`, stamping `main.commit` and `main.version`; Homebrew
## builds it with cgo off and links with goreleaser's flags, which also
## stamp the build time as `main.date`. This recipe builds with cgo off,
## links with `-s -w` and stamps nothing: upstream embeds its `version`
## file (`1.5.1`) with `go:embed`, and prints the commit, next to the date,
## only when `main.date` is set. A build-time date would make two builds of
## the same source differ, so it is left unset, as nixpkgs leaves it, and
## `xq --version` prints `xq version 1.5.1`. Spack has no package for it.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`. See
## `go_package`'s docstring for why the Go shape reaches the guarantee
## through the toolchain instead of through a manifest committed here.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  XqVersion* = "1.5.1"
  XqSourceUrl* =
    "https://github.com/sibprogrammer/xq/archive/refs/tags/v" & XqVersion &
      ".tar.gz"
  XqSourceSha256* =
    "d57579a6c2009f3bd0f6b6f66f12744eb895575b767e7a02a099003c6bdcda3d"
  XqLdflags* = "-s -w"
    ## nixpkgs' and Homebrew's strip flags; no `-X` stamps (see above).

package xqSource:
  versions:
    "1.5.1":
      sourceRevision = "v" & XqVersion
      sourceUrl = XqSourceUrl
      sourceRepository = "https://github.com/sibprogrammer/xq.git"

  fetch:
    url: XqSourceUrl
    sha256: XqSourceSha256
    # A GitHub tag archive wraps its tree in one `xq-1.5.1/` directory, so
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go` is the discriminator the `from-source-go` convention recognises,
    # and the whole toolchain: cgo is off, so no C compiler is involved.
    # 1.26.1 is the minimum `go.mod` declares.
    "go >=1.26.1"

  config:
    discard

  executable xq:
    discard

  build:
    setCurrentOwningPackageOverride("xqSource")
    try:
      let pkg = go_package(
        binaryName = "xq",
        # `main.go` is at the module root; `cmd/` holds the cobra command
        # it runs, not a main package.
        mainPackage = ".",
        ldflags = XqLdflags,
      )
      discard pkg.executable("xq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
