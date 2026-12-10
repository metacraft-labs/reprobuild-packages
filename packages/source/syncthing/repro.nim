## `syncthing` from source: continuous peer-to-peer file synchronization.
##
## ## What the version pins
##
## Syncthing 2.2.0, the release `packages/interfaces/syncthing` fetches as
## upstream's prebuilt archives: an alternative realization of one package,
## not a second package. The source is upstream's own release asset,
## `syncthing-source-v2.2.0.tar.gz`, not GitHub's tag archive: it carries
## the generated web GUI (`lib/api/auto/gui.files.go`), which a tag archive
## lacks and which upstream's `build.go` would otherwise regenerate before
## compiling. With it in the tree a plain `go build ./cmd/syncthing`
## embeds the GUI. Its `go.mod` says `go 1.26.2`.
##
## Digest: upstream's own, from the release's `sha256sum.txt.asc`; the
## tarball was downloaded on 2026-12-10 and matched it. Built in the cloud
## sandbox (V2) on 2026-12-10: `repro build packages/source/syncthing
## --tool-provisioning=path --tool-provisioning-for=go=tarball` with
## reprobuild 053c9e1a (0.2.38) and go.dev's Go 1.26.10 gave a static Linux
## x86_64 binary that answers `syncthing --version` with `syncthing v2.2.0
## "Hafnium Hornet" (go1.26.10 linux-amd64) reprobuild@reprobuild 2026-12-08
## 09:51:34 UTC [modernc-sqlite, noupgrade]`.
##
## ## How the build follows upstream and nixpkgs
##
## Upstream builds with `go run build.go build syncthing`, which passes
## `-trimpath` and the ldflags `SyncthingLdflags` reproduces: `-w
## -buildid=` and five `-X` stamps into `lib/build`. The stamps are fixed
## here, because `build.go` would read the git commit time, the user and
## the host name of the machine that runs it:
##
## * `Version` is the release tag, so `syncthing --version` names v2.2.0.
## * `Stamp` is upstream's own release stamp, 1796723494
##   (2026-12-08 09:51:34 UTC): upstream's Linux x86_64 binary reports
##   that date, and the generated GUI file carries the same time.
## * `User` and `Host` say `reprobuild` (nixpkgs says `nix`).
## * `Tags` lists the build tags, as `build.go` would.
##
## The build tag `noupgrade` is nixpkgs' `-no-upgrade`: a package manager
## owns this executable, so syncthing must not replace itself with a
## download. Upstream's own release binaries are built without it.
##
## nixpkgs' one override argument, `target` ("syncthing", "stdiscosrv" or
## "strelaysrv", default "syncthing"), picks which of the module's three
## programs is built. This recipe builds the default: the discovery and
## relay servers are infrastructure a desktop does not run, and the binary
## interface does not publish them either.
##
## ## Why cgo is off, and which SQLite that selects
##
## Every Go recipe in this catalog builds with cgo off (`go_package`'s
## default), so the executable links no C library and runs on any Linux
## host. Syncthing 2 keeps its index in SQLite: with cgo on it uses
## `github.com/mattn/go-sqlite3` (what upstream's Linux release and
## nixpkgs build), with cgo off upstream selects the pure-Go
## `modernc.org/sqlite` driver (`internal/db/sqlite/db_open_nocgo.go`) and
## adds `modernc-sqlite` to the tags `--version` reports. Same database
## format, a different engine underneath.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`, which
## fetches every module through the Go module proxy; see `go_package`'s
## docstring and `packages/source/shfmt`. The tarball also carries a
## `vendor/` tree; `go_package` builds with `-mod=mod`, so the module cache
## the download step verified is what the build reads, not that copy.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SyncthingVersion* = "2.2.0"
  SyncthingSourceSha256* =
    "52c5d17cb293e491485f284f4148cb9d0379c68c087179d350ee7bbb993b5540"
  SyncthingGoMinimum* = "1.26.2"
    ## `go.mod`'s `go` line: a minimum toolchain since Go 1.21.
  SyncthingReleaseStamp* = "1796723494"
    ## 2026-12-08 09:51:34 UTC, upstream's release stamp.
  SyncthingMainPackage* = "./cmd/syncthing"
  SyncthingTags* = @["noupgrade"]
  SyncthingBuildPackage = "github.com/syncthing/syncthing/lib/build"
  SyncthingLdflags* =
    "-w -buildid=" &
    " -X " & SyncthingBuildPackage & ".Version=v" & SyncthingVersion &
    " -X " & SyncthingBuildPackage & ".Stamp=" & SyncthingReleaseStamp &
    " -X " & SyncthingBuildPackage & ".User=reprobuild" &
    " -X " & SyncthingBuildPackage & ".Host=reprobuild" &
    " -X " & SyncthingBuildPackage & ".Tags=noupgrade"

package syncthingSource:
  versions:
    "2.2.0":
      sourceRevision = "v" & SyncthingVersion
      sourceUrl = "https://github.com/syncthing/syncthing/releases/download/v" &
        SyncthingVersion & "/syncthing-source-v" & SyncthingVersion & ".tar.gz"
      sourceRepository = "https://github.com/syncthing/syncthing.git"

  fetch:
    url: "https://github.com/syncthing/syncthing/releases/download/v2.2.0/syncthing-source-v2.2.0.tar.gz"
    sha256: "52c5d17cb293e491485f284f4148cb9d0379c68c087179d350ee7bbb993b5540"
    # The tarball wraps its tree in one `syncthing/` directory, so one
    # component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.2"

  config:
    discard

  executable syncthing:
    discard

  build:
    setCurrentOwningPackageOverride("syncthingSource")
    try:
      let pkg = go_package(
        binaryName = "syncthing",
        mainPackage = SyncthingMainPackage,
        tags = SyncthingTags,
        ldflags = SyncthingLdflags)
      discard pkg.executable("syncthing")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
