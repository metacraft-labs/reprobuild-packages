## `dive` from source: explore a container image layer by layer.
##
## dive shows each layer of an image, what it adds, changes and removes, and
## how much space the image wastes; `dive --ci` turns that into a pass/fail
## check. It reads images from Docker, from Podman (by running the `podman`
## CLI) or from a saved archive, and talks to a container engine only at
## run time. A single pure-Go command with its main package at the module
## root.
##
## ## What the version pins
##
## dive v0.13.1, the latest release and the version the interface at
## `packages/interfaces/dive` fetches as release archives. `go.mod` declares
## `go 1.24`, so the catalog's Go builds it unchanged.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v0.13.1` tag with `git archive` and
## `gzip -n` (the same bytes GitHub serves for the tag), and it matches the
## digest Homebrew-core records for the same archive URL.
##
## ## Prior art mirrored
##
## Upstream's GoReleaser configuration and nixpkgs
## (`pkgs/by-name/di/dive/package.nix`) build the root package with cgo off
## and `-s -w -X main.version=<version>`; upstream also stamps `main.commit`
## and `main.buildTime`, which dive stores but never prints, so this recipe
## leaves them at their defaults, as nixpkgs does. `dive version` prints
## `dive 0.13.1`. No build tags or patches. The pinned nixpkgs still lists
## btrfs-progs, gpgme and lvm2 as Linux build inputs; they date from dive
## 0.9.0, which linked containers/libpod through cgo, and current nixpkgs has
## dropped them because 0.9.1 and later reach Podman through its CLI. This
## recipe declares none of them. Nixpkgs also installs completions generated
## with `dive completion`; this recipe publishes the command only. Nixpkgs
## exposes no feature options and Spack has no dive package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.
##
## Status: not built through `repro` (no V2 run yet). Outside the build
## graph, a plain `go build` of this source with this recipe's flags, cgo off
## and go.dev's Go 1.25.4 built it (2026-12-10): `dive version` reported
## `dive 0.13.1`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DiveVersion* = "0.13.1"
  DiveSourceSha256* =
    "2a9666e9c3fddd5e2e5bad81dccda520b8102e7cea34e2888f264b4eb0506852"

package diveSource:
  versions:
    "0.13.1":
      sourceRevision = "v" & DiveVersion
      sourceUrl = "https://github.com/wagoodman/dive/archive/refs/tags/v" &
        DiveVersion & ".tar.gz"
      sourceRepository = "https://github.com/wagoodman/dive.git"

  fetch:
    url: "https://github.com/wagoodman/dive/archive/refs/tags/v0.13.1.tar.gz"
    sha256: "2a9666e9c3fddd5e2e5bad81dccda520b8102e7cea34e2888f264b4eb0506852"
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

  executable dive:
    discard

  build:
    setCurrentOwningPackageOverride("diveSource")
    try:
      let pkg = go_package(
        binaryName = "dive",
        mainPackage = ".",
        # Without it, `dive version` prints `dive No version provided`.
        ldflags = "-s -w -X main.version=" & DiveVersion,
        cgo = false)
      discard pkg.executable("dive")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
