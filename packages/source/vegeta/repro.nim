## `vegeta` from source: the constant-rate HTTP load-testing tool.
##
## Vegeta drives an HTTP service at a fixed request rate (`vegeta attack`)
## and turns the results into latency reports, histograms and plots
## (`vegeta report`, `vegeta plot`). It is one Go module whose main package
## is the repository root, so this is the plain `from-source-go` shape: one
## command, no cgo.
##
## ## What the version pins
##
## 12.13.0, upstream's latest release, the same version the
## `packages/interfaces/vegeta` release-archive arm fetches. `go.mod`
## declares `go 1.22` and no `toolchain`.
##
## The recipe nevertheless asks for Go 1.26 (`go >=1.26`, as
## node_exporter's recipe does), so Nix and tarball provisioning resolve
## the same Go release as a path-mode build with go.dev's Go 1.26.10 (today
## the `go` identity's 1.26.10 tarball) and yield the same binary; with
## `go >=1.22`, Nix provisioning picked the 1.23.4 tarball and built a
## different one. The `go` identity offers Go
## 1.26 only for Linux, so the recipe has no macOS or Windows realization
## until that identity gains a 1.26 tarball for them.
##
## Upstream moved the `v12.13.0` tag by one commit after the Go module proxy
## had cached it: proxy.golang.org serves the parent commit (4b240c3089fa)
## as v12.13.0, while the tag, its GitHub archive and upstream's release
## binaries are commit 507c4f028fba, which adds a stable sort to the plot
## command. This recipe builds the tag archive, so it builds the released
## tree; `go install …@v12.13.0` would not.
##
## ## Provenance
##
## * Source digest: the SHA-256 of GitHub's tag archive, computed over a
##   byte-identical reproduction of it (`git archive` of tag `v12.13.0`,
##   commit 507c4f028fba, through `gzip -n`). It equals the digest Homebrew,
##   Void Linux and MacPorts record for the same archive; the copies on
##   Void's and MacPorts' distfile mirrors
##   (https://sources.voidlinux.org/vegeta-12.13.0/v12.13.0.tar.gz and
##   https://distfiles.macports.org/go/vegeta-12.13.0.tar.gz) are
##   byte-identical to the reproduction, and the unpacked tree equals the
##   source hash Nixpkgs pins.
## * Build: built on 2026-12-10 (x86_64 Linux) with `repro build
##   --tool-provisioning=path packages/source/vegeta`, reprobuild
##   053c9e1a27d2 and go.dev's Go 1.26.10: a static binary with SHA-256
##   19be6e9a55274b24eafaf55f874c534dda9ac03866965e8890e19f4c470b1166,
##   which a second build from another checkout, with fresh caches,
##   reproduced. Rebuilt on 2026-12-15 (x86_64 Linux) with
##   `--tool-provisioning=nix` and reprobuild 7925def1228c (0.2.38), where
##   `go >=1.26` resolves to the `go` identity's Go 1.26.10 tarball arm:
##   the same SHA-256. The build-output test checks the stamps and attacks
##   a loopback HTTP listener it starts.
##
## ## Prior art
##
## Upstream's release build (`make vegeta`) first runs its `generate`
## target: it installs the latest easyjson and vfsgen (`go install
## …@latest`, and `go get` for vfsgen, which edits `go.mod`) and reruns
## `go generate ./...`. Those generators are unpinned, so the recipe skips
## that step and builds the generated sources the tag commits
## (`lib/*_easyjson.go`) as they are. The build itself is
## `CGO_ENABLED=0 go build -a -tags=netgo` with
## `-s -w -extldflags "-static"` and three stamps:
## `main.Version` from `git describe` (`v12.13.0`), `main.Commit` (the full
## commit) and `main.Date` (the build time, as `date +'%FT%TZ%z'`). The
## recipe keeps the tag, the strip flags and the stamps, but stamps the
## commit's own time in upstream's format, so for a given Go release the
## same tree always yields the same binary. It drops `-a` (a clean build
## already rebuilds everything) and `-extldflags "-static"` (with cgo off,
## Go's internal linker already produces a static binary and never runs an
## external one).
##
## Nixpkgs (`pkgs/by-name/ve/vegeta/package.nix`) builds `subPackages
## = [ "." ]` with cgo left at its default (on), `-s -w`,
## `-extldflags '-static'` and the same three stamps, but stamps `Version`
## without the `v`, a fixed epoch date, and a `Commit` left at 12.12.0's
## (03ca49e9b419); it has no options. Spack has no vegeta package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  VegetaVersion* = "12.13.0"
  VegetaCommit* = "507c4f028fbad80168f3b734dab9530d3aabfefa"
    ## The commit tag `v12.13.0` points at. A tag archive carries no `.git`,
    ## so the build cannot read it; upstream's Makefile stamps the full
    ## `git rev-parse HEAD`.
  VegetaCommitDate* = "2025-10-31T11:29:56Z+0000"
    ## The commit's committer time in UTC, in the `%FT%TZ%z` format
    ## upstream's Makefile stamps the build time with.
  VegetaSourceUrl* =
    "https://github.com/tsenart/vegeta/archive/refs/tags/v" &
      VegetaVersion & ".tar.gz"
  VegetaSourceSha256* =
    "4a360c815f5a8bdcae6db184860788696bb1c63d6999cc676e47690fc8b659e5"
  VegetaLdflags* =
    "-s -w -X main.Version=v" & VegetaVersion &
      " -X main.Commit=" & VegetaCommit &
      " -X main.Date=" & VegetaCommitDate

package vegetaSource:
  versions:
    "12.13.0":
      sourceRevision = "v" & VegetaVersion
      sourceUrl = VegetaSourceUrl
      sourceRepository = "https://github.com/tsenart/vegeta.git"

  fetch:
    url: VegetaSourceUrl
    sha256: VegetaSourceSha256
    # The tag archive wraps its tree in `vegeta-<version>/`; one component
    # of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.22`; the recipe asks for 1.26 so that the
    # provisioning modes resolve the same Go release (see the header). cgo
    # is off, so the Go toolchain is the whole build.
    "go >=1.26"

  config:
    discard

  executable vegeta:
    discard

  build:
    setCurrentOwningPackageOverride("vegetaSource")
    try:
      let pkg = go_package(
        binaryName = "vegeta",
        # The command's main package is the module root.
        mainPackage = ".",
        # Upstream's release tag. It selects Go's own DNS resolver, which a
        # cgo-off Linux build uses anyway, and is recorded in the build
        # information as in upstream's binary.
        tags = @["netgo"],
        ldflags = VegetaLdflags,
      )
      discard pkg.executable("vegeta")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
