## `etcd` from source: the distributed key-value store, with its `etcdctl`
## client and `etcdutl` offline utility.
##
## Developers run a single-node etcd locally for Kubernetes-style control
## planes, service discovery and leader election. The three commands come
## from one release and one dependency closure, so they are one recipe
## (`go_package`'s `extraBinaries`), the way upstream's release archive
## ships them together.
##
## ## What the version pins, and why not 3.7
##
## 3.6.17, the latest release of etcd's 3.6 line, which upstream still
## maintains alongside 3.7. The 3.7 releases ship a `go.work` at the root of
## the tree: Go then builds in workspace mode, which refuses the
## `-mod=mod` that `go_package` passes for its offline build. 3.6.17 has no
## `go.work`, and its root module `go.etcd.io/etcd/v3` both requires and
## `replace`s the server, etcdctl and etcdutl modules with their directories
## in the tree. Building their import paths from the root therefore uses the
## local sources, verified by the root `go.sum`, without workspace mode.
## Moving to 3.7 needs the Go constructor to build with `GOWORK=off`.
## `go.mod` declares `go 1.26.0`.
##
## ## Provenance
##
## * Source digest: the SHA-256 of GitHub's tag archive, computed over a
##   byte-identical reproduction of it (`git archive` of tag `v3.6.17`,
##   commit 0689586e360e, through `gzip -n`); the unpacked tree equals the
##   source hash Nixpkgs pins for `etcd_3_6`.
## * Build: built in the cloud sandbox (V2), 2026-12-10: a path-mode
##   `repro build` with Go 1.26.11, then `etcd --version`, `etcdctl version`,
##   `etcdutl version` and a put/get round trip on a loopback port.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/et/etcd_3_6`) builds three `buildGoModule`s with
## `modRoot` `./server`, `./etcdutl` and `./etcdctl`, `CGO_ENABLED=0` and
## `-X go.etcd.io/etcd/api/v3/version.GitSHA=GitNotFound`, the value
## upstream's own `scripts/build_lib.sh` writes when there is no git
## checkout. This recipe stamps the release's commit instead, as upstream's
## release binaries do, so `etcd --version` reports the same `Git SHA` as
## theirs. Spack's `etcd` is a plain `GoPackage` with no variants and stops
## at 3.6.12.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  EtcdVersion* = "3.6.17"
  EtcdCommit* = "0689586"
    ## The commit tag `v3.6.17` points at, abbreviated as upstream's build
    ## script (`git rev-parse --short HEAD`) writes it.
  EtcdSourceUrl* =
    "https://github.com/etcd-io/etcd/archive/refs/tags/v" & EtcdVersion &
      ".tar.gz"
  EtcdSourceSha256* =
    "9856e1643abcdcaa44f4747fcb0e7435c8d298559059675b9f8caf8e29764e51"
  EtcdLdflags* = "-X go.etcd.io/etcd/api/v3/version.GitSHA=" & EtcdCommit
  EtcdServerPackage* = "go.etcd.io/etcd/server/v3"
  EtcdctlPackage* = "go.etcd.io/etcd/etcdctl/v3"
  EtcdutlPackage* = "go.etcd.io/etcd/etcdutl/v3"

package etcdSource:
  versions:
    "3.6.17":
      sourceRevision = "v" & EtcdVersion
      sourceUrl = EtcdSourceUrl
      sourceRepository = "https://github.com/etcd-io/etcd.git"

  fetch:
    url: EtcdSourceUrl
    sha256: EtcdSourceSha256
    # The tag archive wraps its tree in `etcd-<version>/`; one component of
    # strip lands the root `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26.0`; cgo is off, as in upstream's build.
    "go >=1.26"

  config:
    discard

  executable etcd:
    discard

  executable etcdctl:
    discard

  executable etcdutl:
    discard

  build:
    setCurrentOwningPackageOverride("etcdSource")
    try:
      # Import paths, not directories: each command is a module of its own,
      # reached from the root module through its `replace` directive.
      let pkg = go_package(
        binaryName = "etcd",
        mainPackage = EtcdServerPackage,
        ldflags = EtcdLdflags,
        extraBinaries = @[
          ("etcdctl", EtcdctlPackage),
          ("etcdutl", EtcdutlPackage),
        ],
      )
      discard pkg.executable("etcd")
      discard pkg.executable("etcdctl")
      discard pkg.executable("etcdutl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
