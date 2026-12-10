## `restic` from source: the fast, secure, efficient backup program.
##
## ## What the version pins
##
## restic 0.20.0, the release `packages/interfaces/restic` fetches as
## upstream's prebuilt Windows archive. Upstream ships its Linux and macOS
## builds as bare `.bz2` executables, which no archive realization takes,
## so on those platforms this recipe is how the catalog realizes restic.
## The source is upstream's own release asset, `restic-0.20.0.tar.gz`,
## which wraps its tree in `restic-0.20.0/`. Its `go.mod` says
## `go 1.26.10`.
##
## Digest: upstream's own, from the release's `SHA256SUMS`; the tarball was
## downloaded on 2026-12-10 and matched it. Built in the cloud sandbox (V2)
## on 2026-12-10: `repro build packages/source/restic
## --tool-provisioning=path --tool-provisioning-for=go=tarball` with
## reprobuild 053c9e1a (0.2.38) and go.dev's Go 1.26.10 gave a static Linux
## x86_64 binary that answers `restic version` (restic has no `--version`
## flag) with `restic 0.20.0 compiled with go1.26.10 on linux/amd64`.
##
## ## How the build follows upstream, nixpkgs and Spack
##
## * `./cmd/restic`, as upstream's release script, nixpkgs
##   (`subPackages`) and Spack (`build_directory`) all build.
## * No version stamp: restic's version is a constant in its source
##   (`internal/global`), so `restic version` reports 0.20.0 as it is.
## * `-s -w`, as upstream links its releases.
## * The build tag `disable_grpc_modules`, which upstream's release script
##   always passes: it compiles out the gRPC transport of the Google Cloud
##   Storage client, which restic's GCS backend does not use (it speaks the
##   JSON API), and keeps the executable the size upstream ships. nixpkgs
##   and Spack pass no tags; this recipe keeps upstream's so both
##   realizations of the package hold the same program.
## * Not the tag `selfupdate`, which upstream's release script also passes
##   and nixpkgs and Spack leave out: a package manager owns this
##   executable, so `restic self-update` must not replace it.
##
## Neither nixpkgs nor Spack exposes an option for restic. At run time
## nixpkgs puts `openssh` and `rclone` on restic's PATH (the `sftp:` and
## `rclone:` backends start them) and, on Linux, `fusermount3` (for
## `restic mount`); this recipe declares none of them, because each is
## needed only by the backend or command that names it.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`, which
## fetches every module through the Go module proxy; see `go_package`'s
## docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ResticVersion* = "0.20.0"
  ResticSourceSha256* =
    "7def5bbe05e62640f7b030b865b6f304701fd876f7836f5a6a603b56e1f4e30a"
  ResticGoMinimum* = "1.26.10"
    ## `go.mod`'s `go` line: a minimum toolchain since Go 1.21.
  ResticMainPackage* = "./cmd/restic"
  ResticTags* = @["disable_grpc_modules"]
  ResticLdflags* = "-s -w"

package resticSource:
  versions:
    "0.20.0":
      sourceRevision = "v" & ResticVersion
      sourceUrl = "https://github.com/restic/restic/releases/download/v" &
        ResticVersion & "/restic-" & ResticVersion & ".tar.gz"
      sourceRepository = "https://github.com/restic/restic.git"

  fetch:
    url: "https://github.com/restic/restic/releases/download/v0.20.0/restic-0.20.0.tar.gz"
    sha256: "7def5bbe05e62640f7b030b865b6f304701fd876f7836f5a6a603b56e1f4e30a"
    # The tarball wraps its tree in one `restic-0.20.0/` directory, so one
    # component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.10"

  config:
    discard

  executable restic:
    discard

  build:
    setCurrentOwningPackageOverride("resticSource")
    try:
      let pkg = go_package(
        binaryName = "restic",
        mainPackage = ResticMainPackage,
        tags = ResticTags,
        ldflags = ResticLdflags)
      discard pkg.executable("restic")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
