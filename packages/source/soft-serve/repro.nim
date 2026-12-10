## `soft-serve` from source: Charm's self-hosted Git server
## (charmbracelet/soft-serve), as one static, pure-Go executable, `soft`.
##
## ## What the version pins
##
## soft-serve 0.12.4, the release `packages/interfaces/soft-serve` realizes
## from upstream's binaries: an alternative realization of one package, not
## a second package.
##
## The source is upstream's own release source archive,
## `soft-serve-0.12.4.tar.gz` from the GitHub release, which goreleaser cuts
## from the tag (commit `SoftServeCommit`). Its SHA-256 is the one
## upstream's `checksums.txt` for the release lists; the archive was
## downloaded and the digest recomputed to match (2026-12-10), and its files
## are the tag's tree byte for byte. The archive has no `<repo>-<version>`
## directory, so nothing is stripped.
##
## Build status: built in the cloud sandbox (V2), 2026-12-10: a path-mode
## `repro build packages/source/soft-serve` on x86_64 Linux with Go 1.26.11,
## and the build-output test beside this recipe ran the result.
##
## ## How it is built
##
## `go_package` on `./cmd/soft` with cgo off, as upstream's release build has
## it (`CGO_ENABLED=0`). Nothing in the module needs cgo: the SQLite driver
## is `modernc.org/sqlite`, a pure-Go translation, and the Postgres driver
## is `lib/pq`. The ldflags are upstream's (charmbracelet/meta
## `goreleaser-soft-serve.yaml`): `-s -w`, `main.Version=v0.12.4`,
## `main.CommitSHA` and `main.CommitDate`, the commit's own date rather than
## the day of the build, so `soft --version` prints what the archive
## realization prints. nixpkgs stamps the bare `0.12.4` and no commit; the
## recipe follows upstream so the two realizations of this package agree.
##
## `go.mod` says `go 1.26.6` with `toolchain go1.26.10`. The `toolchain`
## line is a floor too: an older `go` would try to download go1.26.10, so
## `nativeBuildDeps` asks for at least that.
##
## ## What it needs at run time
##
## The server runs `git` (`upload-pack`, `receive-pack`, `upload-archive`
## and the clones behind imports and mirrors), and the repository hooks it
## writes are `#!/usr/bin/env bash` scripts, so both are runtime
## dependencies. nixpkgs wraps `soft` to put exactly these two on `PATH`.
## A `git` older than 2.33 turns repository imports and mirror syncs off;
## the server still runs. The `ssh` client is needed only to import or
## mirror from an `ssh://` remote, and is not declared.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/so/soft-serve/package.nix`: `buildGoModule` with
## `-s -w -X main.Version`, `doCheck = false`, the `git` and `bash` wrapper
## above, and the NixOS VM test `nixosTests.soft-serve`. It exposes no
## override arguments or feature flags, so there is no option to mirror in
## `config:`; the server's own settings are runtime configuration
## (`config.yaml`, which the NixOS module writes from `settings`), not build
## options. Spack has no soft-serve package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SoftServeVersion* = "0.12.4"
  SoftServeCommit* = "52ba4c852667ff464675b0876fcb1ca2da257dce"
    ## The commit `refs/tags/v0.12.4` names.
  SoftServeCommitDate* = "2026-10-23T06:56:02Z"
    ## That commit's committer date, in UTC, as goreleaser renders it.
  SoftServeSourceUrl* =
    "https://github.com/charmbracelet/soft-serve/releases/download/v" &
    SoftServeVersion & "/soft-serve-" & SoftServeVersion & ".tar.gz"
  SoftServeSourceSha256* =
    "5c6d2668ac06aeda8c6e8c0eaf19c4ef33557869426a187ec8e9b6e0350ba400"
  SoftServeLdflags* =
    "-s -w" &
    " -X main.Version=v" & SoftServeVersion &
    " -X main.CommitSHA=" & SoftServeCommit &
    " -X main.CommitDate=" & SoftServeCommitDate

package softServeSource:
  versions:
    "0.12.4":
      sourceRevision = "v" & SoftServeVersion
      sourceUrl = SoftServeSourceUrl
      sourceRepository = "https://github.com/charmbracelet/soft-serve.git"

  fetch:
    url: SoftServeSourceUrl
    sha256: SoftServeSourceSha256
    # goreleaser's source archive holds the tree at its root, with no
    # `<repo>-<version>` directory to strip.
    extractStrip: 0

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    # `go 1.26.6` plus `toolchain go1.26.10` in `go.mod`.
    "go >=1.26.10"

  config:
    discard

  executable soft:
    discard

  build:
    setCurrentOwningPackageOverride("softServeSource")
    try:
      let pkg = go_package(
        binaryName = "soft",
        mainPackage = "./cmd/soft",
        ldflags = SoftServeLdflags,
        cgo = false)
      discard pkg.executable("soft")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # Run by the server for every fetch and push, and by its hooks.
    "git"
    "bash"
