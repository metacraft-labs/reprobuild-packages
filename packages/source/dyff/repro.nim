## `dyff` from source: a semantic diff for YAML and JSON documents.
##
## One command, pure Go, cgo off: the `from-source-go` shape as `shfmt`
## uses it.
##
## ## Source and digest
##
## 1.12.0, from the GitHub tag archive: upstream's releases carry binaries
## only. Upstream publishes no checksum for the tag archive. The SHA-256
## below was computed over bytes downloaded on 2026-12-10 from MacPorts'
## distfiles mirror of this same archive
## (`https://distfiles.macports.org/go/dyff-1.12.0.tar.gz`, 1,221,871
## bytes), because GitHub's archive host did not answer from the machine the
## digest was taken on. It equals the SHA-256 and size MacPorts' `dyff`
## Portfile records for the GitHub tag archive, and
## `git archive --format=tar --prefix=dyff-1.12.0/ v1.12.0 | gzip -cn` over
## the upstream tag reproduces the same bytes.
##
## ## Build
##
## Module `github.com/homeport/dyff` (`go 1.25.0`), command at
## `./cmd/dyff`. `dyff version` prints `internal/cmd.version`, which is
## empty unless stamped; upstream's release config and Nixpkgs
## (`pkgs/by-name/dy/dyff/package.nix`) both stamp it with `-X`, as this
## recipe does. Both also pass `-s -w`; the catalog's Go recipes keep
## symbols, as `shfmt` does. Nixpkgs generates bash, fish and zsh
## completions by running the built command; `go_package` stages the
## executable only, so they are not installed. Nixpkgs exposes no feature
## arguments and Spack has no package, so no options are mirrored. The
## closure is pinned by the tarball's `go.sum`, verified by
## `go mod download` (see `go_package`).
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with Go 1.27.4 on 2026-12-10, whose `dyff version` reports `dyff version
## 1.12.0`. GitHub's archive host did not answer there, so the fetch step
## checked an archive placed from the mirror above against this digest
## instead of downloading it; the URL itself is still to be fetched once.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DyffVersion* = "1.12.0"
  DyffSourceUrl* = "https://github.com/homeport/dyff/archive/refs/tags/v" &
    DyffVersion & ".tar.gz"
  DyffSourceSha256* =
    "3edeb78b3166fc7ba4cdea1c9339eacbd57d768f27a77564adf58dc8819df75f"

package dyffSource:
  versions:
    "1.12.0":
      sourceRevision = "v" & DyffVersion
      sourceUrl = DyffSourceUrl
      sourceRepository = "https://github.com/homeport/dyff.git"

  fetch:
    url: DyffSourceUrl
    sha256: DyffSourceSha256
    # The tag archive wraps its tree in `dyff-1.12.0/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.25.0`, a minimum toolchain since Go 1.21.
    # cgo is off, so no C compiler is involved.
    "go >=1.25"

  config:
    discard

  executable dyff:
    discard

  build:
    setCurrentOwningPackageOverride("dyffSource")
    try:
      let pkg = go_package(
        binaryName = "dyff",
        # `cmd/gendoc` is the other main package, a documentation
        # generator that is not part of what this package publishes.
        mainPackage = "./cmd/dyff",
        # Without the stamp `dyff version` reports `(development)`.
        ldflags = "-X github.com/homeport/dyff/internal/cmd.version=" &
          DyffVersion,
      )
      discard pkg.executable("dyff")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
