## `wishlist` from source: Charm's SSH directory (charmbracelet/wishlist),
## as one static, pure-Go executable.
##
## ## What the version pins
##
## wishlist 0.15.2, the release `packages/interfaces/wishlist` realizes from
## upstream's binaries: an alternative realization of one package, not a
## second package.
##
## The source is upstream's own release source archive,
## `wishlist-0.15.2.tar.gz` from the GitHub release, which goreleaser cuts
## from the tag (commit `WishlistCommit`). Its SHA-256 is the one upstream's
## `checksums.txt` for the release lists; the archive was downloaded and the
## digest recomputed to match (2026-12-10), and its files are the tag's tree
## byte for byte. The archive has no `<repo>-<version>` directory, so
## nothing is stripped.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10: a path-mode
## `repro build packages/source/wishlist` on x86_64 Linux with Go 1.26.11,
## and the build-output test beside this recipe ran the result.
##
## ## How it is built
##
## `go_package` on `./cmd/wishlist` with cgo off, as upstream's release
## build has it (`CGO_ENABLED=0`). The ldflags are upstream's
## (charmbracelet/meta `goreleaser-full.yaml`): `-s -w`,
## `main.Version=v0.15.2` and `main.CommitSHA`, so `wishlist --version`
## prints `wishlist version v0.15.2`, what the archive realization prints.
## nixpkgs stamps the bare version; the recipe follows upstream so the two
## realizations of this package agree. Upstream also passes
## `-X main.CommitDate`, which names no variable in this release and is left
## out.
##
## `go.mod` says `go 1.23.0` with `toolchain go1.24.1`. The `toolchain` line
## is a floor too: an older `go` would try to download go1.24.1, so
## `nativeBuildDeps` asks for at least that.
##
## ## What it needs at run time
##
## Nothing outside itself: it opens its SSH sessions in process
## (`golang.org/x/crypto/ssh`), reading `~/.ssh/config` and the SSH agent's
## socket when there is one, rather than running an `ssh` client.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/wi/wishlist/package.nix`: `buildGoModule` with
## `-s -w -X main.Version` and `doCheck = false`. It exposes no override
## arguments or feature flags, so there is no option to mirror in
## `config:`. Spack has no wishlist package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  WishlistVersion* = "0.15.2"
  WishlistCommit* = "6dcef6b396223086852258bcff1aca9d368cccb5"
    ## The commit `refs/tags/v0.15.2` names (2025-06-11T11:14:52Z).
  WishlistSourceUrl* =
    "https://github.com/charmbracelet/wishlist/releases/download/v" &
    WishlistVersion & "/wishlist-" & WishlistVersion & ".tar.gz"
  WishlistSourceSha256* =
    "9e72da5820f04f57a8c619e9c0439133e35c9764e7b24642f419de948dc32d0a"
  WishlistLdflags* =
    "-s -w" &
    " -X main.Version=v" & WishlistVersion &
    " -X main.CommitSHA=" & WishlistCommit

package wishlistSource:
  versions:
    "0.15.2":
      sourceRevision = "v" & WishlistVersion
      sourceUrl = WishlistSourceUrl
      sourceRepository = "https://github.com/charmbracelet/wishlist.git"

  fetch:
    url: WishlistSourceUrl
    sha256: WishlistSourceSha256
    # goreleaser's source archive holds the tree at its root, with no
    # `<repo>-<version>` directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    # `go 1.23.0` plus `toolchain go1.24.1` in `go.mod`.
    "go >=1.24.1"

  config:
    discard

  executable wishlist:
    discard

  build:
    setCurrentOwningPackageOverride("wishlistSource")
    try:
      let pkg = go_package(
        binaryName = "wishlist",
        mainPackage = "./cmd/wishlist",
        ldflags = WishlistLdflags,
        cgo = false)
      discard pkg.executable("wishlist")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
