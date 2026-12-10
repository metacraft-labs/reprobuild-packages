## `editorconfig-checker` from source.
##
## Built in the cloud sandbox (V2): `repro build` of this directory with
## path-provisioned tools (Go 1.26.11, which switched to go1.27.0 as
## described below; `go version` reads go1.27.0 from the binary) installed
## `usr/bin/editorconfig-checker`, whose `--version` prints `v4.0.2`. It
## passes a tree that keeps its `.editorconfig` and, on one that does not,
## prints the same report with the same exit status 1 as the release
## binary. The archive host was not reachable from the sandbox, so the
## fetch step was handed the reproduced archive and checked it against the
## digest below. The fleet build (V3) has not run.
##
## ## Where the source comes from
##
## The GitHub archive of the `v4.0.2` tag (commit
## `0adfdb012938ada0cf563a40f2fceaf9466290ca`). Its SHA-256 is the one
## Homebrew's and Arch Linux's editorconfig-checker packages record for that
## URL, and a `git archive` of the tag, gzipped with `gzip -n`, reproduces it
## byte for byte (2026-12-10). The module closure is pinned by the `go.sum`
## inside it.
##
## ## The module and the command
##
## The module is `github.com/editorconfig-checker/editorconfig-checker/v4`
## (the `/v4` suffix is part of its identity) and the command lives at
## `./cmd/editorconfig-checker`. No cgo: the build needs only the Go
## toolchain.
##
## ## Which Go
##
## `go.mod` says `go 1.26.0` and `toolchain go1.27.0`. The catalog's newest Go
## is 1.26.10, which meets the `go` line, so the floor below is that line.
## `go_package` leaves `GOTOOLCHAIN` at its default, under which Go 1.26
## switches to the newer release the toolchain line names: the module
## download step fetches go1.27.0 from the Go module proxy, verified against
## the Go checksum database, and the build runs it. That stays true until the
## catalog carries Go 1.27 or the constructor can set `GOTOOLCHAIN=local`.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ed/editorconfig-checker/package.nix` at
## `addf7cf5f383a3101ecfba091b98d0a1263dc9b8` (3.6.0, the catalog's pinned
## nixpkgs) and at `f13cc2263db2091fb4650f8029eb334455cbde33` (4.0.2). Spack
## has no editorconfig-checker package (spack-packages at
## `6421b5b7866b8e356568a1fa2b7f83634cb27cb6`). Mirrored: the
## `./cmd/editorconfig-checker` main package and a static (`CGO_ENABLED=0`)
## `-trimpath` build. Not mirrored, each for the reason given:
##
## * nixpkgs' `-X main.version=4.0.2`. The source already sets
##   `version = "v4.0.2"`, and upstream's release flags (`-s -w`, used here)
##   leave it alone, so `--version` prints `v4.0.2` as the release binaries
##   do; the nixpkgs flag would print `4.0.2`.
## * The man page nixpkgs installs from `docs/editorconfig-checker.1`:
##   `go_package` installs the command only.
##
## ## What the version pins
##
## 4.0.2, the same version `packages/interfaces/editorconfig-checker` fetches
## as a release archive: an alternative realization of one package, not a
## second package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  EditorconfigCheckerVersion* = "4.0.2"
  EditorconfigCheckerSourceUrl* =
    "https://github.com/editorconfig-checker/editorconfig-checker/" &
    "archive/refs/tags/v" & EditorconfigCheckerVersion & ".tar.gz"
  EditorconfigCheckerSourceSha256* =
    "0b84c5090d3f48db1bdfab454b7cde79adb26015d1a2731bba59bc1a636276bb"
  EditorconfigCheckerLdflags* = "-s -w"

package editorconfigCheckerSource:
  versions:
    "4.0.2":
      sourceRevision = "v" & EditorconfigCheckerVersion
      sourceUrl = EditorconfigCheckerSourceUrl
      sourceRepository =
        "https://github.com/editorconfig-checker/editorconfig-checker.git"

  fetch:
    url: EditorconfigCheckerSourceUrl
    sha256: EditorconfigCheckerSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "go >=1.26"

  config:
    discard

  executable "editorconfig-checker":
    discard

  build:
    setCurrentOwningPackageOverride("editorconfigCheckerSource")
    try:
      let pkg = go_package(binaryName = "editorconfig-checker",
                           mainPackage = "./cmd/editorconfig-checker",
                           ldflags = EditorconfigCheckerLdflags)
      discard pkg.executable("editorconfig-checker")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
