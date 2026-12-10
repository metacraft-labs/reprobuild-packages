## `rclone` from source: syncs files and directories to and from cloud
## storage.
##
## ## What the version pins
##
## rclone 1.76.1, the release `packages/interfaces/rclone` fetches as
## upstream's prebuilt archives: an alternative realization of one package,
## not a second package. The source is upstream's own release asset,
## `rclone-v1.76.1.tar.gz` (Spack builds from the same asset), which wraps
## its tree in `rclone-v1.76.1/`. Its `go.mod` says `go 1.26.0`. Upstream
## also publishes `rclone-v1.76.1-vendor.tar.gz`; the module closure comes
## through `go mod download` instead, as for every Go recipe here.
##
## Digest: upstream's own, from the release's `SHA256SUMS`; the tarball was
## downloaded on 2026-12-10 and matched it. Built in the cloud sandbox (V2)
## on 2026-12-10: `repro build packages/source/rclone
## --tool-provisioning=path --tool-provisioning-for=go=tarball` with
## reprobuild 053c9e1a (0.2.38) and go.dev's Go 1.26.10 gave a static Linux
## x86_64 binary that answers `rclone --version` with `rclone v1.76.1`.
##
## ## How the build follows upstream, nixpkgs and Spack
##
## * The module root, `.`, is the `rclone` command (`subPackages = [ "." ]`
##   in nixpkgs).
## * `-s -w -X github.com/rclone/rclone/fs.Version=v1.76.1`: upstream's
##   Makefile and nixpkgs both stamp `fs.Version`, so `rclone --version`
##   names the release; Spack stamps it too (without the `v`, which
##   upstream's own binaries carry).
## * The build tag `noselfupdate`, as nixpkgs builds it: a package manager
##   owns this executable, so `rclone selfupdate` must not replace it.
##
## nixpkgs' one override argument, `enableCmount` (default true), adds the
## `cmount` command, a FUSE mount through cgofuse, with the tags `cmount`
## and `fuse3` and libfuse3 at build and run time. This recipe leaves it
## off: `cmount` needs cgo and a C toolchain, and every Go recipe in this
## catalog builds cgo-free, static executables. `rclone mount` is still
## built: on Linux it speaks the FUSE protocol itself (`bazil.org/fuse`) and
## needs only `fusermount` at run time, as upstream's own Linux release
## binaries do, which are built with cgo off as well. Spack exposes no
## option.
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
  RcloneVersion* = "1.76.1"
  RcloneSourceSha256* =
    "94a46df7e1d2ba67c0d7f55e00906f70da14010a449507df8c6b85d59a6fb6f2"
  RcloneGoMinimum* = "1.26.0"
    ## `go.mod`'s `go` line: a minimum toolchain since Go 1.21.
  RcloneMainPackage* = "."
  RcloneTags* = @["noselfupdate"]
  RcloneLdflags* =
    "-s -w -X github.com/rclone/rclone/fs.Version=v" & RcloneVersion

package rcloneSource:
  versions:
    "1.76.1":
      sourceRevision = "v" & RcloneVersion
      sourceUrl = "https://github.com/rclone/rclone/releases/download/v" &
        RcloneVersion & "/rclone-v" & RcloneVersion & ".tar.gz"
      sourceRepository = "https://github.com/rclone/rclone.git"

  fetch:
    url: "https://github.com/rclone/rclone/releases/download/v1.76.1/rclone-v1.76.1.tar.gz"
    sha256: "94a46df7e1d2ba67c0d7f55e00906f70da14010a449507df8c6b85d59a6fb6f2"
    # The tarball wraps its tree in one `rclone-v1.76.1/` directory, so one
    # component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.26.0"

  config:
    discard

  executable rclone:
    discard

  build:
    setCurrentOwningPackageOverride("rcloneSource")
    try:
      let pkg = go_package(
        binaryName = "rclone",
        mainPackage = RcloneMainPackage,
        tags = RcloneTags,
        ldflags = RcloneLdflags)
      discard pkg.executable("rclone")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
