## `htmltest` from source: wjdp/htmltest, the checker for generated static
## sites, through the `from-source-go` shape.
##
## ## What the version pins, and where the digest comes from
##
## 0.17.0, upstream's newest release and the version
## `packages/interfaces/htmltest` fetches as release archives -- an
## alternative realization of one package, not a second package. The
## source is the GitHub tag archive; upstream publishes checksums for its
## binary archives only, so the fetch pins the tag archive by the SHA-256
## Homebrew records for the same URL.
##
## The network this recipe was written from refused GitHub archive
## downloads, so the digest was checked without downloading the URL: the
## archive was rebuilt from the upstream tag with `git archive` (the same
## command reproduces the digest this catalog records for shfmt's 3.12.0
## tag archive byte for byte), and the rebuilt archive has this digest.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this
## recipe from that rebuilt archive, which the fetch step verified against
## the digest below, then `htmltest --version` and a check of a fixture
## site with external links skipped.
##
## ## Prior art, and what this recipe mirrors
##
## nixpkgs (`pkgs/by-name/ht/htmltest`, 0.17.0) builds the module root with
## `-w -s -X main.version=0.17.0`, which is what this recipe passes:
## `main.version` is empty unless stamped, and upstream's own release
## stamps the bare version. Homebrew also stamps `main.date` with the build
## time, which would make two builds of the same source differ, so it is
## left out, as nixpkgs leaves it. nixpkgs skips upstream's tests because
## they reach the network; this recipe does not run them either. Spack has
## no package for it.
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
  HtmltestVersion* = "0.17.0"
  HtmltestSourceUrl* =
    "https://github.com/wjdp/htmltest/archive/refs/tags/v" & HtmltestVersion &
      ".tar.gz"
  HtmltestSourceSha256* =
    "2c89e56c837f4d715db9816942e007c973ba58de53d249abc80430c4b7e72f88"
  HtmltestLdflags* = "-s -w -X main.version=" & HtmltestVersion
    ## nixpkgs' flags: stripped, and the version upstream's release stamps.

package htmltestSource:
  versions:
    "0.17.0":
      sourceRevision = "v" & HtmltestVersion
      sourceUrl = HtmltestSourceUrl
      sourceRepository = "https://github.com/wjdp/htmltest.git"

  fetch:
    url: HtmltestSourceUrl
    sha256: HtmltestSourceSha256
    # A GitHub tag archive wraps its tree in one `htmltest-0.17.0/`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go` is the discriminator the `from-source-go` convention recognises,
    # and the whole toolchain: cgo is off, so no C compiler is involved.
    # `go.mod` declares `go 1.13`, a language-version floor rather than a
    # toolchain pin; the catalog's current Go builds it, as for shfmt.
    "go >=1.23"

  config:
    discard

  executable htmltest:
    discard

  build:
    setCurrentOwningPackageOverride("htmltestSource")
    try:
      let pkg = go_package(
        binaryName = "htmltest",
        # `main.go` is at the module root; `htmltest/`, `htmldoc/` and the
        # other directories are its library packages.
        mainPackage = ".",
        ldflags = HtmltestLdflags,
      )
      discard pkg.executable("htmltest")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
