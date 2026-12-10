## `croc` from source.
##
## Sends files and folders between two computers through an end-to-end
## encrypted relay. A plain `go build` of one command with cgo off, the
## same `from-source-go` shape as `shfmt`.
##
## Not built with repro: the contract test beside this file checks the
## recipe's declarations. A direct build of this source with Go 1.26, the
## flags below and no `git` on PATH produced a static `croc` reporting
## `croc version 11.2.2`.
##
## ## What the version pins
##
## 11.2.2, the version `packages/interfaces/croc` fetches as a release
## archive: an alternative realization of one package, not a second
## package. It is not upstream's newest release. Every release from 11.2.3
## on declares `go 1.27.x` in `go.mod`, a minimum toolchain since Go 1.21,
## and the catalog's Go is 1.26. 11.2.2 declares `go 1.26.0`.
##
## ## The source
##
## Upstream's release asset `croc_v11.2.2_src.tar.gz`, not the tag archive:
## its SHA-256 is published in upstream's `croc_v11.2.2_checksums.txt`, and
## the downloaded bytes match it. It is the tag's tree plus a `vendor/`
## directory (`go mod vendor`). The build does not use that copy: the Go
## shape runs `go mod download`, which verifies every module against the
## `go.sum` inside this tarball, and builds with `-mod=mod` from that
## verified cache.
##
## The tarball also carries an empty `.git` directory skeleton. `go build`
## stamps VCS information by default (`-buildvcs=auto`) and fails on that
## skeleton when `git` is on PATH, but silently omits the stamp when it is
## not. So `git` must stay out of `nativeBuildDeps`: the build's PATH holds
## only what the recipe declares.
##
## ## Build flags
##
## Upstream's release workflow builds the root package with
## `CGO_ENABLED=0 -trimpath -tags netgo,osusergo` and
## `-ldflags "-s -w -buildid="`; nixpkgs (`pkgs/by-name/cr/croc`) builds
## `subPackages = [ "." ]` with no extra flags, and Spack's `croc` package
## has no variants. This recipe follows upstream's tags and ldflags (the
## constructor already passes `-trimpath`, cgo off and an empty build id)
## and nixpkgs' choice of command: only `croc`, not upstream's separate
## `croc-update` self-updater, which a package manager supersedes. The
## version is a source constant (`src/version/version.go`), so no `-X`
## stamp is needed: `croc --version` prints `croc version 11.2.2`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CrocVersion* = "11.2.2"
  CrocSourceUrl* = "https://github.com/schollz/croc/releases/download/v" &
    CrocVersion & "/croc_v" & CrocVersion & "_src.tar.gz"
  CrocSourceSha256* =
    "698bdccf2aaeff3142371407f8f1b1f07a0065ccc50676ce06ff4cbc330eda2d"
  CrocBuildTags* = @["netgo", "osusergo"]
    ## Go's own DNS resolver and user lookup, as upstream's release build.
  CrocLdflags* = "-s -w"
    ## Upstream's release ldflags without `-buildid=`, which the Go shape
    ## already passes.

package crocSource:
  versions:
    "11.2.2":
      sourceRevision = "v" & CrocVersion
      sourceUrl = CrocSourceUrl
      sourceRepository = "https://github.com/schollz/croc.git"

  fetch:
    url: CrocSourceUrl
    sha256: CrocSourceSha256
    # The tarball wraps its tree in one `croc-v11.2.2` directory, so one
    # component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` declares `go 1.26.0`; cgo is off, so no C compiler.
    "go >=1.26"

  config:
    discard

  executable croc:
    discard

  build:
    setCurrentOwningPackageOverride("crocSource")
    try:
      let pkg = go_package(
        binaryName = "croc",
        mainPackage = ".",
        ldflags = CrocLdflags,
        tags = CrocBuildTags,
      )
      discard pkg.executable("croc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
