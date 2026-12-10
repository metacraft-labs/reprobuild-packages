## `gotestsum` from source: the `go test` runner, one static executable.
##
## gotestsum built as a single pure-Go executable with cgo off, as upstream's
## release build is (`.project/goreleaser.yml`: `CGO_ENABLED=0`), so it links
## no C library and runs unchanged from its store prefix on any x86-64 Linux.
##
## ## What the version pins
##
## Release 1.13.0, commit `c4a0df2e75a225d979a444342dd3db752b53619f`,
## upstream's tag archive. The module is `gotest.tools/gotestsum` and its
## main package is the module root. `go.mod` declares `go 1.24.0`, a minimum
## toolchain, so the recipe asks the catalog's `go` for 1.24 or newer.
##
## ## The version string
##
## At 1.13.0, `gotestsum --version` prints the main module's version from
## the build information and nothing else: the `-X
## gotest.tools/gotestsum/cmd.version` flag in upstream's goreleaser
## configuration (and in nixpkgs) names a variable that does not exist in
## this release, so it has no effect. A build from a tarball has no module
## version, so this recipe's executable prints `gotestsum version (devel)`,
## as nixpkgs' does. Upstream fixed this after the release (commit
## `47842dbc0c69364e0bacb61cc1ac4fce5ed2b6c5`, which Homebrew backports as a
## patch); this recipe carries no patch and passes no no-op flag.
##
## ## Digest
##
## The GitHub tag archive answered 403 from the cloud sandbox this recipe
## was written in, so its SHA-256 was not taken from downloaded bytes. It is
## the digest Homebrew publishes for this URL (`Formula/g/gotestsum.rb`), and
## it equals a reproduction with
## `git archive --format=tar --prefix=gotestsum-1.13.0/ v1.13.0 | gzip -n`.
## Upstream publishes no source checksum.
##
## ## Prior art
##
## nixpkgs (`pkgs/by-name/go/gotestsum/package.nix`): `subPackages =
## [ "." ]`, `-s -w` plus the no-op version flag, `doCheck = false`, no
## options. This recipe builds the same package with `-s -w`. Spack has no
## package for it. `contrib/notify`, a separate program, is not built by
## either.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Verification
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this directory
## with the host's tools (`--tool-provisioning=path`) and the catalog's go.dev
## Go 1.26.10 archive (`--tool-provisioning-for go=tarball`). The executable is
## static, built with `CGO_ENABLED=0` and `-trimpath`; `gotestsum --version`
## printed `gotestsum version (devel)`, and `gotestsum --format testname --
## ./...` ran a sample module's one test to `DONE 1 tests`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GotestsumVersion* = "1.13.0"
  GotestsumCommit* = "c4a0df2e75a225d979a444342dd3db752b53619f"
  GotestsumSourceSha256* =
    "e64d58e1bf4f4c4b82b3a703ed5046ea2b4eb827d2a7ba2ead3216bb5fb85547"
  GotestsumLdflags* = "-s -w"

package gotestsumSource:
  versions:
    "1.13.0":
      sourceRevision = "v" & GotestsumVersion
      sourceUrl = "https://github.com/gotestyourself/gotestsum/archive/refs/tags/v" &
        GotestsumVersion & ".tar.gz"
      sourceRepository = "https://github.com/gotestyourself/gotestsum.git"

  fetch:
    url: "https://github.com/gotestyourself/gotestsum/archive/refs/tags/v1.13.0.tar.gz"
    sha256: "e64d58e1bf4f4c4b82b3a703ed5046ea2b4eb827d2a7ba2ead3216bb5fb85547"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.24.0`: a minimum toolchain, not a preference. The
    # whole toolchain this package needs: cgo is off.
    "go >=1.24"

  config:
    discard

  executable gotestsum:
    discard

  build:
    setCurrentOwningPackageOverride("gotestsumSource")
    try:
      let pkg = go_package(
        binaryName = "gotestsum",
        # The main package is the module root.
        mainPackage = ".",
        ldflags = GotestsumLdflags,
        cgo = false)
      discard pkg.executable("gotestsum")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
