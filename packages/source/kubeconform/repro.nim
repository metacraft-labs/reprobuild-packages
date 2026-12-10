## `kubeconform` from source: a Kubernetes manifest validator. One static
## executable.
##
## Status: built in the cloud sandbox (V2), 2026-12-10,
## `--tool-provisioning=path` with Go from the catalog's release archive
## (1.26.10); `kubeconform -v` reported v0.8.0, and against a local schema
## it accepted a valid Deployment and rejected an invalid one. The source
## digest is published by Homebrew and was matched here (see "The source
## digest" below); upstream publishes no checksum for its tag archives.
##
## ## What the version pins
##
## kubeconform 0.8.0, upstream's latest release, from its tag archive
## (commit `KubeconformCommit`): the same release
## `packages/interfaces/kubeconform` fetches as binaries. `go.mod` declares
## `go 1.26`, a minimum toolchain (https://go.dev/doc/toolchain), so the
## recipe asks for the catalog's Go 1.26. The command is the module's
## `./cmd/kubeconform`; `./examples` (a demo `main`) and the nested
## `openapi2jsonschema-go` module are not built. The archive also carries a
## committed macOS executable of that helper
## (`openapi2jsonschema-go/openapi2jsonschema`, removed upstream after the
## release); the build neither reads nor runs it.
##
## ## How the version is stamped
##
## `cmd/kubeconform` declares `var version = "development"`, which
## `kubeconform -v` prints. Upstream's GoReleaser build stamps
## `-X main.version=v0.8.0`, with `CGO_ENABLED=0`, `-trimpath` and the
## `netgo` tag; Nixpkgs (`pkgs/by-name/ku/kubeconform/package.nix`) and
## Homebrew stamp the same value with `-s -w` and cgo off. This recipe
## passes Nixpkgs' `-s -w -X main.version=v0.8.0`, so `kubeconform -v`
## prints `v0.8.0`, as the release binaries do. With cgo off, Go's own DNS
## resolver is the only one compiled in, which is what upstream's `netgo`
## tag asks for.
##
## ## Options and prior art
##
## Nixpkgs exposes no option and applies no patch. Upstream vendors its
## dependencies (`vendor/`) and builds with `-mod=vendor`; the Go
## constructor here downloads the same modules and verifies them against
## the archive's `go.sum` instead, as for every Go recipe in the catalog.
## Spack has no kubeconform package.
##
## ## The source digest
##
## `KubeconformSourceSha256` is the digest Homebrew
## (`Formula/k/kubeconform.rb`) publishes for this archive. github.com
## archive downloads are refused from the sandbox this recipe was written
## in, so the bytes were reproduced from the tag the way GitHub produces
## them (`git archive --prefix=kubeconform-0.8.0/ v0.8.0 | gzip -cn`) and
## hash to Homebrew's value.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  KubeconformVersion* = "0.8.0"
  KubeconformCommit* = "02374e583d700721f57300fae78e11acd27ee539"
    ## The commit `refs/tags/v0.8.0` names (a lightweight tag).
  KubeconformSourceSha256* =
    "c345de9c3207f2d24628c64fe3cb9bed55c4248b12c181efe81ee907d6c994f2"
  KubeconformLdflags* = "-s -w -X main.version=v" & KubeconformVersion

package kubeconformSource:
  versions:
    "0.8.0":
      sourceRevision = "v" & KubeconformVersion
      sourceUrl = "https://github.com/yannh/kubeconform/archive/refs/tags/v" &
        KubeconformVersion & ".tar.gz"
      sourceRepository = "https://github.com/yannh/kubeconform.git"

  fetch:
    url: "https://github.com/yannh/kubeconform/archive/refs/tags/v0.8.0.tar.gz"
    sha256: "c345de9c3207f2d24628c64fe3cb9bed55c4248b12c181efe81ee907d6c994f2"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26`: a minimum, not a preference. cgo is off, so
    # Go is the whole toolchain.
    "go >=1.26"

  config:
    discard

  executable kubeconform:
    discard

  build:
    setCurrentOwningPackageOverride("kubeconformSource")
    try:
      let pkg = go_package(
        binaryName = "kubeconform",
        mainPackage = "./cmd/kubeconform",
        ldflags = KubeconformLdflags,
        cgo = false)
      discard pkg.executable("kubeconform")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
