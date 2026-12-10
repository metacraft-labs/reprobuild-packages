## `tut` from source: the Mastodon terminal client, through the
## `from-source-go` shape.
##
## ## What the version pins
##
## 2.0.1, upstream's newest release, and the version the pinned nixpkgs and
## the release binary in `packages/interfaces/tut` provide: an alternative
## realization of one package, not a second package. Upstream tags its
## releases without a `v`, so the Go module proxy knows the tag only as a
## pseudo-version; the source is GitHub's archive of the tag.
##
## ## Where the digest comes from
##
## Upstream publishes no checksum for the tag archive, and github.com
## refuses archive downloads from the sandbox this recipe was written in.
## The SHA-256 is computed over the archive as Alpine's distfiles mirror
## (`distfiles.alpinelinux.org/distfiles/edge/tut-2.0.1.tar.gz`) serves it,
## downloaded on 2026-12-10. The same bytes match the SHA-512 Alpine's
## `community/tut` APKBUILD records for `archive/refs/tags/2.0.1.tar.gz`, and
## the SHA-256 is the one both the Arch User Repository's `tut` and `tut-bin`
## packages record for that URL. Built in the cloud sandbox (V2) from those
## bytes; a build that downloads from github.com is the check still owed.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the archive, which `go mod download` verifies;
## see `go_package` and `packages/source/shfmt`. 2.0.1 is upstream's last
## release (January 2023), and its `go.mod` is as old (it requires
## `golang.org/x/net` 0.5.0 and `tcell` 2.5.4). Alpine carries a patch that
## moves those requirements to newer releases; nixpkgs builds the release
## as tagged, and so does this recipe.
##
## ## The build
##
## The main package is the module root, and the version is a constant in
## `main.go`, so no `-X` stamp is needed. Every dependency builds without
## cgo, so `CGO_ENABLED=0` (the Go shape's default) costs nothing: the
## result is a static executable, like upstream's `tut-amd64-static`.
## Neither nixpkgs nor Spack (which has no tut package) exposes a build
## option, so the recipe has none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TutVersion* = "2.0.1"
  TutSourceUrl* = "https://github.com/RasmusLindroth/tut/archive/refs/tags/" &
    TutVersion & ".tar.gz"
  TutSourceSha256* =
    "afa8c49036461a36c091d83ef51f9a3bbd938ee78f817c6467175699a989b863"

package tutSource:
  versions:
    "2.0.1":
      sourceRevision = TutVersion
      sourceUrl = TutSourceUrl
      sourceRepository = "https://github.com/RasmusLindroth/tut.git"

  fetch:
    url: "https://github.com/RasmusLindroth/tut/archive/refs/tags/2.0.1.tar.gz"
    sha256: "afa8c49036461a36c091d83ef51f9a3bbd938ee78f817c6467175699a989b863"
    # A GitHub tag archive wraps its tree in one `tut-2.0.1/` directory, so
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # The whole toolchain: cgo is off, so no C compiler is involved.
    "go >=1.23"

  config:
    discard

  executable tut:
    discard

  build:
    setCurrentOwningPackageOverride("tutSource")
    try:
      let pkg = go_package(binaryName = "tut", mainPackage = ".")
      discard pkg.executable("tut")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
