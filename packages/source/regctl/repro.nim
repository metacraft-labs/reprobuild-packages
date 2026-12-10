## `regctl` from source: regclient's registry CLI, as one static, cgo-free
## executable.
##
## ## What the version pins
##
## regclient 0.12.0, the release `packages/interfaces/regctl` fetches as a
## binary: an alternative realization of one package, not a second package.
## The source is upstream's tag archive; the Go module is
## `github.com/regclient/regclient` and the command lives at
## `./cmd/regctl`.
##
## The digest is of the tag archive's bytes. GitHub's archive endpoint did
## not answer the sandbox this recipe was written in, so the archive was
## reproduced from the `v0.12.0` tag (commit `RegctlCommit`) with
## `git archive --format=tar --prefix=regclient-0.12.0/ v0.12.0 | gzip -cn`,
## the way GitHub makes it. Its SHA-256 is the one below, and it equals the
## SHA-256 Homebrew's `regclient` formula records for this same URL,
## computed over the archive GitHub served (2026-12-10). Upstream signs its
## binaries but publishes no checksum for a source archive.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go 1.26.10,
## its fetch step given the reproduced archive and checking it against the
## digest below, made a static executable whose `regctl version` reports the
## tag `v0.12.0`. Its commit, ref and date read `unknown`: they come from
## version-control data a build from an archive does not have, and upstream's
## link flags stamp only the tag.
##
## ## How it is built
##
## As upstream's Makefile builds the binaries it releases (`make
## artifacts`): `./cmd/regctl`, `CGO_ENABLED=0`, `-trimpath`, and `-s -w
## -buildid=` with the tag stamped into
## `github.com/regclient/regclient/internal/version.vcsTag`, so
## `regctl version` reports `v0.12.0` as the release binary does. Upstream's
## flags also pass `-extldflags -static`, which only reaches an external
## linker and so changes nothing without cgo; it is left out. `go.mod`
## declares `go 1.26.0`, a minimum toolchain (https://go.dev/doc/toolchain).
##
## Prior art. Nixpkgs (`pkgs/by-name/re/regclient/package.nix`, also 0.12.0)
## builds the same way (`CGO_ENABLED=0`, `-s -w`, the same `vcsTag`) and
## installs `regbot`, `regctl` and `regsync` together, each in its own
## output, with shell completions. Spack has no package for it. This
## package is the CLI, so the recipe builds `regctl` only, and it has no
## build options because neither prior art exposes one. The completions are
## not installed, since the Go shape installs executables only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RegctlSourceVersion* = "0.12.0"
  RegctlCommit* = "8456fdb494a62ede3e352a80ee554a88925cea0c"
    ## The commit `refs/tags/v0.12.0` names.
  RegctlSourceUrl* =
    "https://github.com/regclient/regclient/archive/refs/tags/v0.12.0.tar.gz"
  RegctlSourceSha256* =
    "5da3b423ad9f0d2389a6f59ac3c000907317bdc019b7e61fc1e1bacc3b3b25b1"
  RegctlMainPackage* = "./cmd/regctl"
  RegctlLdflags* =
    "-s -w -buildid= -X github.com/regclient/regclient/internal/version." &
    "vcsTag=v" & RegctlSourceVersion
    ## Upstream's `LD_FLAGS` for its release binaries, less the
    ## `-extldflags -static` that a cgo-free link never uses.

package regctlSource:
  versions:
    "0.12.0":
      sourceRevision = "v" & RegctlSourceVersion
      sourceUrl = RegctlSourceUrl
      sourceRepository = "https://github.com/regclient/regclient.git"

  fetch:
    url: "https://github.com/regclient/regclient/archive/refs/tags/v0.12.0.tar.gz"
    sha256: "5da3b423ad9f0d2389a6f59ac3c000907317bdc019b7e61fc1e1bacc3b3b25b1"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. `cgo` is off,
    # so no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable regctl:
    discard

  build:
    setCurrentOwningPackageOverride("regctlSource")
    try:
      let pkg = go_package(
        binaryName = "regctl",
        mainPackage = RegctlMainPackage,
        ldflags = RegctlLdflags,
      )
      discard pkg.executable("regctl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
