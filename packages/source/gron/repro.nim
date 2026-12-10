## `gron` from source: flatten JSON so `grep` works on it.
##
## gron turns a JSON document into one assignment per value
## (`json.a[1].b = 2;`), so ordinary line tools can search and diff it, and
## `gron --ungron` assembles the lines back into JSON. A single pure-Go
## command with its main package at the module root.
##
## ## What the version pins
##
## gron v0.7.1, the latest release and the version the interface at
## `packages/interfaces/gron` fetches as release archives: an alternative
## realization of one package, not a second package. `go.mod` declares
## `go 1.15`, so the catalog's Go builds it unchanged.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v0.7.1` tag with `git archive` and
## `gzip -n` (the same bytes GitHub serves for the tag), and it matches the
## digest Homebrew-core records for the same archive URL.
##
## ## Prior art mirrored
##
## Nixpkgs (`pkgs/by-name/gr/gron/package.nix`) builds the root package with
## `-s -w -X main.gronVersion=<version>` and no build tags, cgo setting or
## patches; it exposes no feature options, and neither does this recipe.
## Spack has no gron package. Upstream's own release script passes no `-X`,
## so its binaries report `gron version dev`; this recipe stamps the release
## as nixpkgs does, so `gron --version` reports `gron version 0.7.1`.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Status: not built through `repro` (no V2 run yet). Outside the build
## graph, a plain `go build` of this source with this recipe's flags, cgo off
## and go.dev's Go 1.25.4 built it (2026-12-10): `gron --version` reported
## `gron version 0.7.1`, and `gron` then `gron --ungron` round-tripped a
## sample document.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GronVersion* = "0.7.1"
  GronSourceSha256* =
    "1c98f2ef2ba03558864b1ab5e9c4b47a2e89d3ffaf24cfa0ac75cd38d775feb4"

package gronSource:
  versions:
    "0.7.1":
      sourceRevision = "v" & GronVersion
      sourceUrl = "https://github.com/tomnomnom/gron/archive/refs/tags/v" &
        GronVersion & ".tar.gz"
      sourceRepository = "https://github.com/tomnomnom/gron.git"

  fetch:
    url: "https://github.com/tomnomnom/gron/archive/refs/tags/v0.7.1.tar.gz"
    sha256: "1c98f2ef2ba03558864b1ab5e9c4b47a2e89d3ffaf24cfa0ac75cd38d775feb4"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. One
    # exact Go release, as `packages/source/geth` explains, so the Nix and
    # the tarball provisioning build with the same compiler.
    "go ==1.25.4"

  config:
    discard

  executable gron:
    discard

  build:
    setCurrentOwningPackageOverride("gronSource")
    try:
      let pkg = go_package(
        binaryName = "gron",
        mainPackage = ".",
        # Upstream's `var gronVersion = "dev"` in main.go; the flags are
        # nixpkgs'.
        ldflags = "-s -w -X main.gronVersion=" & GronVersion,
        cgo = false)
      discard pkg.executable("gron")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
