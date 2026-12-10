## `grpcurl` from source: curl for gRPC servers.
##
## `grpcurl -plaintext localhost:50051 list` lists a server's services
## through server reflection; `grpcurl -d '{"name": "x"}' host:443
## pkg.Service/Method` calls a method with a JSON request and prints the
## JSON response. Schemas come from reflection, `.proto` sources or protoset
## files. One command, built from the module's `./cmd/grpcurl`.
##
## ## What the version pins
##
## grpcurl v1.9.4, the latest release and the version the interface at
## `packages/interfaces/grpcurl` fetches as release archives: an
## alternative realization of one package, not a second package. `go.mod`
## declares `go 1.25.0`, and no module in the closure asks for more.
##
## Go 1.27 turns on `encoding/json/v2` by default, and with it v1.9.4
## panics on a nil input stream; upstream fixed that after the release
## (commit `cfa6ff68`, which Homebrew and Alpine apply as a patch). This
## recipe builds with Go 1.25.4, which does not need it. A move to Go 1.27
## must bring the fix with it.
##
## The source is upstream's tag archive. Its SHA-256 was computed over bytes
## reproduced from the upstream `v1.9.4` tag (commit `cf21d4aca5e9`) with
## `git archive` and `gzip -n`, the same bytes GitHub serves for the tag. It
## matches the digest Homebrew-core records for the same archive URL, and the
## unpacked tree has the NAR hash nixpkgs records for 1.9.4.
##
## ## Prior art mirrored
##
## Upstream's release build (GoReleaser through its Makefile) runs
## `CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X
## main.version=v1.9.4" ./cmd/grpcurl`; this recipe passes the same flags
## (`go_package` adds `-trimpath` itself), so `grpcurl -version` prints
## `grpcurl v1.9.4` as the release archives' binaries do. Nixpkgs
## (`pkgs/by-name/gr/grpcurl/package.nix`) builds `cmd/grpcurl` with the
## same flags but stamps the version without its `v`; it sets no build
## tags or patches and exposes no feature options, and neither does this
## recipe. Spack has no grpcurl package.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball (gRPC, protobuf, protoreflect and
## their closure), verified by `go mod download`; see `go_package`'s
## docstring and `packages/source/shfmt`.
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build` of this
## directory with the host's tools (`--tool-provisioning=path`) and the
## catalog's go.dev Go 1.25.4 archive (`--tool-provisioning-for go=tarball`).
## GitHub's archive host refused the sandbox, so the fetch read the archive
## described above from its scratch directory, and the recipe's sha256 check
## passed on it. The executable is static, built with `CGO_ENABLED=0` and
## `-trimpath`. `grpcurl -version` printed `grpcurl v1.9.4`.
## `list` and `describe` read a sample service from a local `.proto` file
## (`-import-path`, `-proto`); no gRPC server ran in the sandbox to call.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GrpcurlVersion* = "1.9.4"
  GrpcurlSourceSha256* =
    "bea899ba2f483a951bf40aa05d41e069dd2f7bfe52d2a229717abfdb5620cb7c"
  GrpcurlLdflags* = "-s -w -X main.version=v" & GrpcurlVersion
    ## Upstream's `var version = noVersion` in cmd/grpcurl/grpcurl.go,
    ## stamped as its GoReleaser build does: the tag, leading `v` included.

package grpcurlSource:
  versions:
    "1.9.4":
      sourceRevision = "v" & GrpcurlVersion
      sourceUrl = "https://github.com/fullstorydev/grpcurl/archive/refs/tags/v" &
        GrpcurlVersion & ".tar.gz"
      sourceRepository = "https://github.com/fullstorydev/grpcurl.git"

  fetch:
    url: "https://github.com/fullstorydev/grpcurl/archive/refs/tags/v1.9.4.tar.gz"
    sha256: "bea899ba2f483a951bf40aa05d41e069dd2f7bfe52d2a229717abfdb5620cb7c"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved. One
    # exact Go release, as `packages/source/geth` explains, so the Nix and
    # the tarball provisioning build with the same compiler; `go.mod` asks
    # for 1.25.0 or newer, and Go 1.27 would need upstream's later fix (see
    # the header).
    "go ==1.25.4"

  config:
    discard

  executable grpcurl:
    discard

  build:
    setCurrentOwningPackageOverride("grpcurlSource")
    try:
      let pkg = go_package(
        binaryName = "grpcurl",
        # The module root is the `grpcurl` library; the command is here.
        mainPackage = "./cmd/grpcurl",
        ldflags = GrpcurlLdflags,
        cgo = false)
      discard pkg.executable("grpcurl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
