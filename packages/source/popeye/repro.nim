## `popeye` from source: the Kubernetes cluster sanitizer. One static
## executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `popeye version` reported 0.22.1 with the pinned commit and
## its date. The source digest is published by packagers and was matched
## here (see "The source digest" below); upstream publishes no checksum for
## its tag archives.
##
## ## What the version pins
##
## popeye 0.22.1, upstream's latest release, from its tag archive (commit
## `PopeyeCommit`): the same release `packages/interfaces/popeye` fetches
## as binaries. `go.mod` declares module `github.com/derailed/popeye` and
## `go 1.23.0`, a language floor only (https://go.dev/doc/toolchain); the
## recipe asks for Go 1.26, so the build gets the catalog's supported Go
## rather than the oldest Go that compiles it, whose `net/http` and
## `crypto/tls` are out of support. The command is the module root.
##
## ## How the version is stamped
##
## Upstream's release (`.goreleaser.yml`) builds with `CGO_ENABLED=0`,
## `-trimpath` and `-s -w -X github.com/derailed/popeye/cmd.version=0.22.1
## -X ….commit=<commit> -X ….date=<build time>`, the version without a
## leading `v`. A tag archive has no git metadata, so the recipe stamps the
## pinned version and commit itself, and the commit's own date as `date`:
## goreleaser stamps the wall-clock build time, which would make every
## build differ. Without the stamps `popeye version` reports `dev`, `dev`
## and `n/a`.
##
## ## Options and prior art
##
## Nixpkgs (`pkgs/by-name/po/popeye/package.nix`) exposes no option and
## applies no patch; it stamps the version into both `version` and
## `commit`, having no commit at hand, and this recipe stamps the real
## commit as upstream does. Nixpkgs also generates shell completions by
## running the built program; this recipe installs the command alone.
## Alpine patches a dependency for 32-bit targets only, which the 64-bit
## slices built here do not need. Spack has no popeye package.
##
## ## The source digest
##
## `PopeyeSourceSha256` is the digest Homebrew publishes for this archive
## (`Formula/p/popeye.rb`); Arch and Alpine record the matching SHA-512. The
## archive downloaded from this URL on 2026-12-10 is identical to the bytes
## reproduced from the tag the way GitHub produces them (`git archive
## --prefix=popeye-0.22.1/ v0.22.1 | gzip -cn`), and both hash to all three.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PopeyeVersion* = "0.22.1"
  PopeyeCommit* = "35b554961dcdabfa7aba6bd070673c6c24c70884"
    ## The commit the annotated tag `v0.22.1` points at.
  PopeyeCommitDate* = "2025-01-28T15:23:31Z"
    ## `PopeyeCommit`'s committer date, stamped as the build date.
  PopeyeSourceSha256* =
    "f8eef3d6b9cda24f4d9bdc24620c1368cd6a749f1321a499e88b339258e01d92"
  PopeyeLdflags* =
    "-s -w" &
    " -X github.com/derailed/popeye/cmd.version=" & PopeyeVersion &
    " -X github.com/derailed/popeye/cmd.commit=" & PopeyeCommit &
    " -X github.com/derailed/popeye/cmd.date=" & PopeyeCommitDate

package popeyeSource:
  versions:
    "0.22.1":
      sourceRevision = "v" & PopeyeVersion
      sourceUrl = "https://github.com/derailed/popeye/archive/refs/tags/v" &
        PopeyeVersion & ".tar.gz"
      sourceRepository = "https://github.com/derailed/popeye.git"

  fetch:
    url: "https://github.com/derailed/popeye/archive/refs/tags/v0.22.1.tar.gz"
    sha256: "f8eef3d6b9cda24f4d9bdc24620c1368cd6a749f1321a499e88b339258e01d92"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.23.0`, a language floor; the recipe asks for the
    # catalog's supported Go 1.26. cgo is off, so Go is the whole toolchain.
    "go >=1.26"

  config:
    discard

  executable popeye:
    discard

  build:
    setCurrentOwningPackageOverride("popeyeSource")
    try:
      let pkg = go_package(
        binaryName = "popeye",
        mainPackage = ".",
        ldflags = PopeyeLdflags,
        cgo = false)
      discard pkg.executable("popeye")
    finally:
      clearCurrentOwningPackageOverride()
