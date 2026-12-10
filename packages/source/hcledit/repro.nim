## `hcledit` from source: one static, cgo-free executable.
##
## hcledit reads and edits HCL files (Terraform, OpenTofu, Packer, ...) from
## scripts: it gets, sets, appends, removes and renames attributes and blocks
## without disturbing the surrounding formatting. It is the source
## realization of `packages/interfaces/hcledit`, at the same version as that
## interface's release archive.
##
## ## What the version pins
##
## hcledit 0.2.19, upstream's tag archive and newest release. Its `go.mod`
## declares `go 1.26.0`, a minimum toolchain
## (https://go.dev/doc/toolchain), so `nativeBuildDeps` asks for 1.26.
##
## ## The source digest
##
## `HcleditSourceSha256` is the SHA-256 of GitHub's tag archive. Upstream
## publishes no checksum for it, and GitHub's archive host refused the sandbox
## this recipe was written in, so the digest was computed over
## `git archive --format=tar --prefix=hcledit-0.2.19/ v0.2.19 | gzip -n` of
## the tag (commit `bb4b01d6588f70bf04f6a4fc59da10b79dc31cb0`) fetched with
## git. It equals the SHA-256 homebrew-core records for this same archive
## URL, and the pipeline reproduces, byte for byte, the archive digests this
## catalog already pins for shfmt 3.12.0, addlicense 1.2.0 and libgbinder
## 1.1.56.
##
## ## How it is built
##
## `go_package` over the module root, where upstream's `main` package lives,
## with cgo off as in upstream's GoReleaser build (`CGO_ENABLED=0`). Like
## Nixpkgs (`pkgs/by-name/hc/hcledit/package.nix`) it passes no ldflags: the
## version is a constant, `cmd.Version`, which upstream's GoReleaser build
## stamps with the same value. Nixpkgs leaves cgo at Go's default; nothing
## in this module needs it.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## ## Build status
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go
## 1.26.11. `hcledit version` printed `0.2.19`, as upstream's release binary
## does (hcledit has no `--version` flag).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HcleditVersion* = "0.2.19"
  HcleditSourceUrl* =
    "https://github.com/minamijoyo/hcledit/archive/refs/tags/v" &
    HcleditVersion & ".tar.gz"
  HcleditSourceSha256* =
    "c89c66d480caa4365ba6318580964e551ce89b52087c44c6d73daa8a5d83623b"

package hcleditSource:
  versions:
    "0.2.19":
      sourceRevision = "v" & HcleditVersion
      sourceUrl = HcleditSourceUrl
      sourceRepository = "https://github.com/minamijoyo/hcledit.git"

  fetch:
    url: HcleditSourceUrl
    sha256: HcleditSourceSha256
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable hcledit:
    discard

  build:
    setCurrentOwningPackageOverride("hcleditSource")
    try:
      let pkg = go_package(
        binaryName = "hcledit",
        mainPackage = ".",
      )
      discard pkg.executable("hcledit")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
