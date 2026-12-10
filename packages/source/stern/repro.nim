## `stern` from source: multi-pod Kubernetes log tailing, one static
## executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `stern --version` reported 1.34.0 with the pinned commit and
## date. The source digest is from bytes produced here (see "The source
## digest" below), not from an upstream checksum: upstream publishes none
## for its tag archives.
##
## ## What the version pins, and why not the newest release
##
## stern 1.34.0, upstream's tag archive (commit `SternCommit`), the same
## release `packages/interfaces/stern` fetches as a binary. 1.35.0's
## `go.mod` declares `go 1.27.2`, newer than any Go the catalog provides;
## 1.34.0 declares `go 1.26.2`, a minimum toolchain
## (https://go.dev/doc/toolchain), which the catalog's Go 1.26 satisfies.
## Moving to 1.35 waits on the catalog's Go, not on this recipe.
##
## ## How the version is stamped
##
## Upstream's goreleaser build (`.goreleaser.yaml`) is `CGO_ENABLED=0`, no
## build tags, `-s -w` and three `-X` flags into the `cmd` package:
## `version`, `commit` and `date`. A tag archive has no git metadata, so the
## recipe stamps the pinned version and commit itself, and the commit's own
## date as `date`: goreleaser stamps the wall-clock build time, which would
## make every build a different binary. Without the flags `stern --version`
## prints `version: dev`. Nixpkgs (`pkgs/by-name/st/stern/package.nix`)
## stamps only `version`.
##
## ## Options
##
## Neither Nixpkgs nor Spack (which has no stern package) exposes a build
## option. Shell completions (Nixpkgs' `postInstall`) are generated at run
## time by `stern --completion <shell>` and are not installed here.
##
## ## The source digest
##
## github.com archive downloads were refused from the sandbox this recipe
## was written in, while git reads were not. `SternSourceSha256` is the
## SHA-256 of the archive reproduced from the tag the way GitHub produces
## it, `git archive --format=tar.gz --prefix=stern-1.34.0/ v1.34.0`
## compressed with `gzip -cn`. The same method reproduces the digests
## packagers publish for this repository's archives (Homebrew's for 1.35.0,
## Alpine's for 1.33.0) byte for byte; none publishes one for 1.34.0. The
## fetch step checks the digest, so a mismatch with the bytes github.com
## serves fails the build rather than going unnoticed.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SternVersion* = "1.34.0"
  SternCommit* = "b6f1226e8eb72fb182cebfdcb5ef02c40813d6f3"
    ## The commit `refs/tags/v1.34.0` names.
  SternCommitDate* = "2026-05-02T12:19:34Z"
  SternSourceSha256* =
    "1cfec22cef9705e68fc46060ba85164af12bd07ede9264bafb67d11400996e71"
  SternLdflags* =
    "-s -w" &
    " -X github.com/stern/stern/cmd.version=" & SternVersion &
    " -X github.com/stern/stern/cmd.commit=" & SternCommit &
    " -X github.com/stern/stern/cmd.date=" & SternCommitDate

package sternSource:
  versions:
    "1.34.0":
      sourceRevision = "v" & SternVersion
      sourceUrl = "https://github.com/stern/stern/archive/refs/tags/v" &
        SternVersion & ".tar.gz"
      sourceRepository = "https://github.com/stern/stern.git"

  fetch:
    url: "https://github.com/stern/stern/archive/refs/tags/v1.34.0.tar.gz"
    sha256: "1cfec22cef9705e68fc46060ba85164af12bd07ede9264bafb67d11400996e71"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.2`: a minimum, not a preference.
    "go >=1.26.2"

  config:
    discard

  executable stern:
    discard

  build:
    setCurrentOwningPackageOverride("sternSource")
    try:
      let pkg = go_package(
        binaryName = "stern",
        # `main.go` is at the module root and calls into `./cmd`.
        mainPackage = ".",
        ldflags = SternLdflags,
      )
      discard pkg.executable("stern")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
