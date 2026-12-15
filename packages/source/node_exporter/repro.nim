## `node_exporter` from source: Prometheus' exporter for host metrics.
##
## node_exporter serves the kernel's and the hardware's view of a machine
## (CPU, memory, disks, filesystems, network, hwmon and some seventy more
## collectors) as Prometheus metrics on `:9100/metrics`. It is one Go
## module whose main package is the repository root, so this is the plain
## `from-source-go` shape: one command, no cgo. No Linux collector needs
## cgo; the collectors that do are for the BSDs, macOS, AIX and Solaris.
##
## The recipe is Linux-only, and declares so (`platforms [linux]`).
## Upstream builds its macOS releases with cgo on (`.promu-cgo.yml`); with
## cgo off, as `go_package` builds by default, the tree does not compile
## for darwin (the filesystem, meminfo, diskstats and power-supply
## collectors are left with undefined symbols). A macOS build would need
## `cgo = true` and a C toolchain, which this recipe does not provide.
##
## ## What the version pins
##
## 1.13.1, upstream's latest release, the same version the
## `packages/interfaces/node_exporter` release-archive arm fetches. `go.mod`
## declares `go 1.26.0` and no `toolchain`.
##
## ## Provenance
##
## * Source digest: the SHA-256 of GitHub's tag archive, computed over a
##   byte-identical reproduction of it (`git archive` of tag `v1.13.1`,
##   commit 0192dd896337, through `gzip -n`). It equals the SHA-256
##   Homebrew, Arch Linux and openSUSE record for the same archive (Alpine
##   records its SHA-512 instead); the copy on Alpine's distfile mirror
##   (https://distfiles.alpinelinux.org/distfiles/edge/node_exporter-1.13.1.tar.gz)
##   is byte-identical to the reproduction, and the unpacked tree equals the
##   source hash Nixpkgs pins.
## * Build: built on 2026-12-10 (x86_64 Linux) with `repro build
##   --tool-provisioning=path packages/source/node_exporter`, reprobuild
##   053c9e1a27d2 and go.dev's Go 1.26.10: a static binary with SHA-256
##   d1265763809030886e77e1da8d7c0671c75a7eb951d22b9a4be58d7256434cea.
##   Rebuilt on 2026-12-15 (x86_64 Linux) with `--tool-provisioning=nix`
##   and reprobuild 7925def1228c (0.2.38), where `go >=1.26` resolves to
##   the `go` identity's Go 1.26.10 tarball arm: the same SHA-256. The
##   build-output test checks the version stamps and scrapes `/metrics`
##   from the exporter it starts.
##
## ## Prior art
##
## Upstream builds its Linux release with promu (`.promu.yml`): no build
## tags, cgo off, `-extldflags '-static'`, and five
## `github.com/prometheus/common/version` stamps: `Version` (the `VERSION`
## file), `Revision` (the commit), `Branch`, `BuildUser` (`user@host`) and
## `BuildDate` (the build time, as `20060102-15:04:05`). Nixpkgs
## (`pkgs/by-name/pr/prometheus-node-exporter/package.nix`) builds every
## main package of the module except `docs/node-mixin`, with cgo left at
## its default (on), `-s -w`, the version, `nix@nixpkgs` as `BuildUser`,
## and `unknown` for the revision, branch and date; it has no options, and
## Spack has no package.
##
## The recipe takes `-s -w` from Nixpkgs and the stamps from upstream, so
## `node_exporter --version` names the release's commit: `Branch` is
## `HEAD`, which upstream's tag builds report; `BuildDate` is the commit's
## time in promu's format rather than the build time, so for a given Go
## release the same tree always yields the same binary; `BuildUser` is
## `reprobuild`, as in the catalog's kernel recipe. `-extldflags '-static'`
## is dropped: with cgo off, Go's internal linker already produces a static
## binary. The 75 `no<collector>` build tags stay unset, as in both
## upstream's release and Nixpkgs, so every Linux collector is compiled in;
## each one is switched on or off at run time with
## `--[no-]collector.<name>`, without a rebuild.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NodeExporterVersion* = "1.13.1"
  NodeExporterCommit* = "0192dd896337e6eeb5935024cd5d8aec431caf3a"
    ## The commit tag `v1.13.1` points at. A tag archive carries no `.git`,
    ## so the build cannot read it.
  NodeExporterBuildDate* = "20261119-17:31:41"
    ## The commit's committer time in UTC, in promu's `20060102-15:04:05`
    ## format.
  NodeExporterSourceUrl* =
    "https://github.com/prometheus/node_exporter/archive/refs/tags/v" &
      NodeExporterVersion & ".tar.gz"
  NodeExporterSourceSha256* =
    "329f02a71a0bb007e7e700f12ff724b019415730fb60bdf724bf2b28f3d5f223"
  NodeExporterVersionPackage = "github.com/prometheus/common/version"
  NodeExporterLdflags* =
    "-s -w" &
      " -X " & NodeExporterVersionPackage & ".Version=" & NodeExporterVersion &
      " -X " & NodeExporterVersionPackage & ".Revision=" & NodeExporterCommit &
      " -X " & NodeExporterVersionPackage & ".Branch=HEAD" &
      " -X " & NodeExporterVersionPackage & ".BuildUser=reprobuild" &
      " -X " & NodeExporterVersionPackage & ".BuildDate=" &
        NodeExporterBuildDate

package nodeExporterSource:
  ## Linux only: with cgo off, as `go_package` builds it, node_exporter's
  ## darwin collectors do not compile; upstream builds macOS with cgo.
  platforms [linux]

  versions:
    "1.13.1":
      sourceRevision = "v" & NodeExporterVersion
      sourceUrl = NodeExporterSourceUrl
      sourceRepository = "https://github.com/prometheus/node_exporter.git"

  fetch:
    url: NodeExporterSourceUrl
    sha256: NodeExporterSourceSha256
    # The tag archive wraps its tree in `node_exporter-<version>/`; one
    # component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26.0`, a minimum toolchain since Go 1.21. cgo
    # is off, so the Go toolchain is the whole build.
    "go >=1.26"

  config:
    discard

  executable node_exporter:
    discard

  build:
    setCurrentOwningPackageOverride("nodeExporterSource")
    try:
      let pkg = go_package(
        binaryName = "node_exporter",
        # The exporter's main package is the module root. `tools/` holds a
        # second, unrelated main package (an end-to-end test helper) that
        # is not built.
        mainPackage = ".",
        ldflags = NodeExporterLdflags,
      )
      discard pkg.executable("node_exporter")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
