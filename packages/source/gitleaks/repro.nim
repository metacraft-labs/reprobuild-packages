## gitleaks, the secret scanner, built from its release tag.
##
## Source: GitHub's archive of the tag v8.30.1, the latest stable release.
## Upstream publishes no checksum for it. The SHA-256 below is over bytes
## produced here: `git archive --format=tar --prefix=gitleaks-8.30.1/ v8.30.1
## | gzip -cn` from a clone of the tag (commit 83d9cd68, tree 18ffe9ba), which
## reproduces GitHub's archive; Homebrew's formula records the same digest
## for that URL. Not built yet.
##
## The Go module is `github.com/zricethezav/gitleaks/v8` (the repository moved
## to the `gitleaks` organisation; the module path did not), its main package
## is the module root, and `go.mod` requires Go 1.24.11. The dependency
## closure is pinned by the `go.sum` inside the archive (see `shfmt`). Pure
## Go: no C toolchain.
##
## Flags follow Nixpkgs (`pkgs/by-name/gi/gitleaks`) and upstream's
## GoReleaser configuration: `-s -w`, and the release version stamped into
## `version.Version`, which `gitleaks version` prints.
##
## Options: `re2Regex` (default off) builds with the `gore2regex` tag, which
## swaps Go's `regexp` for RE2 compiled to WebAssembly and run by wazero
## (`github.com/wasilibs/go-re2`), still pure Go. Upstream's own release
## binaries are built with it; Nixpkgs and a plain `go build` are not, and
## the default follows them. Spack has no gitleaks package.
##
## `gitleaks git` runs `git log`, so `git` is a run-time dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GitleaksVersion* = "8.30.1"
  GitleaksSourceRepository* = "https://github.com/gitleaks/gitleaks"
  GitleaksSourceUrl* = GitleaksSourceRepository & "/archive/refs/tags/v" &
    GitleaksVersion & ".tar.gz"
  GitleaksSourceSha256* =
    "e90fb266d75837e75894c778bf594ab8e2787f12dce5a62651f21b893eaf9abb"
  GitleaksModulePath* = "github.com/zricethezav/gitleaks/v8"
  GitleaksLdflags* = "-s -w -X=" & GitleaksModulePath &
    "/version.Version=" & GitleaksVersion
  GitleaksRe2Tag* = "gore2regex"
  GitleaksRe2RegexConfigKey* = "package.gitleaksSource.re2Regex"

func gitleaksBuildTags*(re2Regex: bool = false): seq[string] =
  ## The `go build -tags` of a build with or without the RE2 engine.
  if re2Regex: @[GitleaksRe2Tag] else: @[]

proc gitleaksRe2RegexRequested*(): bool =
  readConfigurable[bool](GitleaksRe2RegexConfigKey)

package gitleaksSource:
  versions:
    "8.30.1":
      sourceRevision = "v" & GitleaksVersion
      sourceUrl = GitleaksSourceUrl
      sourceRepository = GitleaksSourceRepository & ".git"

  fetch:
    url: GitleaksSourceUrl
    sha256: GitleaksSourceSha256
    # The tag archive wraps its tree in `gitleaks-<version>/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` requires 1.24.11; `cgo` stays off, so Go is the whole
    # toolchain.
    "go >=1.24.11"

  config:
    ## Use RE2 (WebAssembly, run by wazero) instead of Go's `regexp`: the
    ## `gore2regex` build tag upstream's release binaries use.
    re2Regex: bool = false

  executable gitleaks:
    discard

  build:
    setCurrentOwningPackageOverride("gitleaksSource")
    try:
      let pkg = go_package(
        binaryName = "gitleaks",
        mainPackage = ".",
        ldflags = GitleaksLdflags,
        tags = gitleaksBuildTags(gitleaksRe2RegexRequested()),
      )
      discard pkg.executable("gitleaks")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "git"
