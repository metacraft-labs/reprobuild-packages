## `yamlfmt` from source.
##
## Built in the cloud sandbox (V2): `repro build` of this directory with
## path-provisioned tools (Go 1.26.11) installed `usr/bin/yamlfmt`, whose
## `-version` prints `yamlfmt 0.21.0 (21ca532)` as the release binary's
## does, and which formats a YAML sample byte for byte as the release
## binary does. The archive host was not reachable from the sandbox, so the
## fetch step was handed the reproduced archive and checked it against the
## digest below. The fleet build (V3) has not run.
##
## ## Where the source comes from
##
## The GitHub archive of the `v0.21.0` tag (commit
## `21ca5323a9c87ee37a434e0ca908efc0a89daa07`). Its SHA-256 is the one
## Homebrew's and Spack's yamlfmt packages record for that URL, and a
## `git archive` of the tag, gzipped with `gzip -n`, reproduces it byte for
## byte (2026-12-10). The module closure is pinned by the `go.sum` inside it.
##
## ## The module and the command
##
## The module is `github.com/google/yamlfmt` and the command lives at
## `./cmd/yamlfmt`. No cgo: the build needs only the Go toolchain.
##
## ## Which Go
##
## `go.mod` says `go 1.22` but also `toolchain go1.24.8`. `go_package` leaves
## `GOTOOLCHAIN` at its default, under which a Go older than the toolchain
## line downloads that release and runs it instead. The floor below is
## therefore the toolchain line, so the Go the catalog provides is the Go that
## compiles.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ya/yamlfmt/package.nix` at
## `addf7cf5f383a3101ecfba091b98d0a1263dc9b8` (0.20.0, the catalog's pinned
## nixpkgs) and at `f13cc2263db2091fb4650f8029eb334455cbde33` (0.21.0), and
## spack-packages `repos/spack_repo/builtin/packages/yamlfmt/package.py` at
## `6421b5b7866b8e356568a1fa2b7f83634cb27cb6` (0.21.0, `go@1.22:`,
## `build_directory = "cmd/yamlfmt"`). Mirrored: the `./cmd/yamlfmt` main
## package and nixpkgs' linker flags, `-s -w -X main.version=0.21.0
## -X main.commit=<short commit>`, which are also upstream's goreleaser flags,
## so `yamlfmt -version` prints `yamlfmt 0.21.0 (21ca532)` as the release
## binaries do. Not mirrored: nixpkgs' test run (`go_package` does not run
## tests).
##
## ## What the version pins
##
## 0.21.0, the same version `packages/interfaces/yamlfmt` fetches as a release
## archive: an alternative realization of one package, not a second package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  YamlfmtVersion* = "0.21.0"
  YamlfmtCommit* = "21ca5323a9c87ee37a434e0ca908efc0a89daa07"
  YamlfmtSourceUrl* =
    "https://github.com/google/yamlfmt/archive/refs/tags/v" & YamlfmtVersion &
    ".tar.gz"
  YamlfmtSourceSha256* =
    "9ec915d70e527a94171eaaf6b785d1423222b5b82e7633f80dcc6b66e6a655aa"
  YamlfmtLdflags* =
    "-s -w -X main.version=" & YamlfmtVersion &
    " -X main.commit=" & YamlfmtCommit[0 ..< 7]

package yamlfmtSource:
  versions:
    "0.21.0":
      sourceRevision = "v" & YamlfmtVersion
      sourceUrl = YamlfmtSourceUrl
      sourceRepository = "https://github.com/google/yamlfmt.git"

  fetch:
    url: YamlfmtSourceUrl
    sha256: YamlfmtSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "go >=1.24.8"

  config:
    discard

  executable yamlfmt:
    discard

  build:
    setCurrentOwningPackageOverride("yamlfmtSource")
    try:
      let pkg = go_package(binaryName = "yamlfmt",
                           mainPackage = "./cmd/yamlfmt",
                           ldflags = YamlfmtLdflags)
      discard pkg.executable("yamlfmt")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
