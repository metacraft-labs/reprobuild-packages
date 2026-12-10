## `d2` from source: the D2 diagram language, built with Go.
##
## Realizes `packages/interfaces/d2`. Upstream is `github.com/d2lang/d2`
## (formerly `github.com/terrastruct/d2`); the Go module has the same path
## and its `main` package is the module root.
##
## ## What the version pins
##
## 0.11.0, upstream's newest release (2026-12-09): the annotated tag
## `v0.11.0` on commit `36a642ad864956629474c18ceab7ed9e6132ef3f`, the
## version of the interface's release archives too. The pinned nixpkgs
## carries 0.7.1.
##
## ## Where the digest comes from
##
## Upstream's `SHA256SUMS` covers its release archives, not the tag's source
## archive. The SHA-256 below is over bytes produced here: the tag fetched
## with git and archived the way GitHub serves a tag (`git archive
## --format=tar --prefix=d2-0.11.0/ v0.11.0 | gzip -cn`; 26693899 bytes,
## tree `27e065550eebe1cec6cfb1ef0306e3fd93401d28`). GitHub's archive
## endpoint itself did not answer from the machine that took it. The same
## command reproduces, byte for byte, the archive digest
## `packages/source/shfmt` took from GitHub's download, and Homebrew's `d2`
## formula pins this same SHA-256 for this same URL.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download` (see
## `go_package`). Nothing in the module uses cgo. `go.mod` says `go 1.27.4`,
## which is the toolchain floor below.
##
## ## Build flags
##
## Upstream's own release build (`ci/release/_build.sh`), so that this
## recipe and the interface's release archives realize the same program:
##
## * `-tags=d2release` compiles in only the two code-highlighting palettes
##   the CLI renders with (one light, one dark) rather than Chroma's whole
##   style registry;
## * `-ldflags '-s -w -X github.com/d2lang/d2/lib/version.Version=v0.11.0'`;
##   the `-X` is what makes `d2 --version` print `v0.11.0`.
##
## nixpkgs (`pkgs/by-name/d2/d2`) passes the same `-ldflags` and no tags,
## and has no override options to mirror; Spack has no d2 package. nixpkgs
## also installs upstream's man page (`ci/release/template/man/d2.1`);
## `go_package` stages the binary alone, so this recipe does not.
##
## A smoke run renders SVG (`d2 in.d2 out.svg`); no other output format is
## exercised.
##
## Built in the cloud sandbox (V2): `repro build packages/source/d2
## --tool-provisioning=path` with Go 1.27.4 gave a static `d2` that prints
## `v0.11.0` and renders a fixture to the same SVG document as the Linux
## x86_64 release archive's `d2` (the two executables are not
## byte-identical).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  D2Version* = "0.11.0"
  D2Commit* = "36a642ad864956629474c18ceab7ed9e6132ef3f"
  D2ArchiveUrl* = "https://github.com/d2lang/d2/archive/refs/tags/v" &
    D2Version & ".tar.gz"
  D2ArchiveSha256* =
    "493a8f18459c92897c23c814563e3228d327eb62b2b1f47b42064c26ef6fabf3"
  D2Ldflags* = "-s -w -X github.com/d2lang/d2/lib/version.Version=v" &
    D2Version
  D2BuildTags* = @["d2release"]

package d2Source:
  versions:
    "0.11.0":
      sourceRevision = "v" & D2Version
      sourceUrl = D2ArchiveUrl
      sourceRepository = "https://github.com/d2lang/d2.git"

  fetch:
    url: D2ArchiveUrl
    sha256: D2ArchiveSha256
    # A GitHub tag archive wraps its tree in one `d2-0.11.0/` directory;
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: `cgo` stays off, so no C compiler is involved.
    # 1.27.4 is the `go` directive of upstream's `go.mod`.
    "go >=1.27.4"

  config:
    discard

  executable d2:
    discard

  build:
    setCurrentOwningPackageOverride("d2Source")
    try:
      let pkg = go_package(
        binaryName = "d2",
        mainPackage = ".",
        ldflags = D2Ldflags,
        tags = D2BuildTags,
      )
      discard pkg.executable("d2")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
