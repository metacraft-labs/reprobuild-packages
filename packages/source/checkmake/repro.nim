## `checkmake` from source.
##
## Built in the cloud sandbox (V2): `repro build` of this directory with
## path-provisioned tools (Go 1.26.11) installed `usr/bin/checkmake`, whose
## `--version` prints `checkmake v0.3.2 built at 1970-01-01T00:00:00Z by
## reprobuild with ` (the Go version left empty, as below), and which
## reports the same three violations in a sample Makefile, with the same
## exit status 1, as the release binary does. The archive host was not
## reachable from the sandbox, so the fetch step was handed the reproduced
## archive and checked it against the digest below. The fleet build (V3)
## has not run.
##
## ## Where the source comes from
##
## The GitHub archive of the `v0.3.2` tag (commit
## `59931d556f8f5cf4fbacf2c8390a8122ef7a881d`). Its SHA-256 is the one
## Homebrew's checkmake package records for that URL; the same bytes, under
## the name `checkmake-0.3.2.tar.gz`, were downloaded from Fedora's package
## source cache and hashed here, and a `git archive` of the tag, gzipped with
## `gzip -n`, reproduces them (2026-12-10). The module closure is pinned by
## the `go.sum` inside it.
##
## ## The module and the command
##
## The module is `github.com/checkmake/checkmake` (the project moved there
## from `github.com/mrtazz/checkmake`) and the command lives at
## `./cmd/checkmake`. No cgo: the build needs only the Go toolchain. `go.mod`
## says `go 1.25` and names no toolchain, so that is the floor.
##
## ## What `--version` prints
##
## `checkmake --version` prints `<version> built at <time> by <builder> with
## <go version>`, all four set by the linker. Upstream's release build stamps
## the tag (`v0.3.2`), the wall-clock time, the releaser's git identity and
## `go version`. Here the version is the tag, the time is the epoch and the
## builder is `reprobuild`, so the binary is the same on every build; the Go
## version is left empty, because the recipe cannot name the Go release the
## solver picks (`go version -m` reads it from the binary).
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ch/checkmake/package.nix` at
## `addf7cf5f383a3101ecfba091b98d0a1263dc9b8` (0.2.2, the catalog's pinned
## nixpkgs) and at `f13cc2263db2091fb4650f8029eb334455cbde33` (0.3.2). Spack
## has no checkmake package (spack-packages at
## `6421b5b7866b8e356568a1fa2b7f83634cb27cb6`). Mirrored: the
## `./cmd/checkmake` main package and nixpkgs' linker flags, `-s -w` and a
## fixed `main.buildTime` of `1970-01-01T00:00:00Z`. Not mirrored, each for
## the reason given:
##
## * `main.version=0.3.2` and `main.builder=nixpkgs`: the version keeps the
##   tag's `v` so it reads as the release binaries do, and the builder names
##   this build system.
## * The man page nixpkgs renders from `man/man1/checkmake.1.md` with pandoc:
##   `go_package` installs the command only.
##
## ## What the version pins
##
## 0.3.2, the same version `packages/interfaces/checkmake` fetches as a release
## binary: an alternative realization of one package, not a second package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CheckmakeVersion* = "0.3.2"
  CheckmakeSourceUrl* =
    "https://github.com/checkmake/checkmake/archive/refs/tags/v" &
    CheckmakeVersion & ".tar.gz"
  CheckmakeSourceSha256* =
    "450412ba6500ef7c4c8a0150a5e1a3d2e76591ce9f37609bcbd5508298ad9bef"
  CheckmakeLdflags* =
    "-s -w -X main.version=v" & CheckmakeVersion &
    " -X main.buildTime=1970-01-01T00:00:00Z -X main.builder=reprobuild"

package checkmakeSource:
  versions:
    "0.3.2":
      sourceRevision = "v" & CheckmakeVersion
      sourceUrl = CheckmakeSourceUrl
      sourceRepository = "https://github.com/checkmake/checkmake.git"

  fetch:
    url: CheckmakeSourceUrl
    sha256: CheckmakeSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "go >=1.25"

  config:
    discard

  executable checkmake:
    discard

  build:
    setCurrentOwningPackageOverride("checkmakeSource")
    try:
      let pkg = go_package(binaryName = "checkmake",
                           mainPackage = "./cmd/checkmake",
                           ldflags = CheckmakeLdflags)
      discard pkg.executable("checkmake")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
