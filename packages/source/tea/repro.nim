## `tea` from source -- the Gitea and Forgejo command-line client.
##
## Source: the tag archive gitea.com serves for v0.16.0
## (commit 9c12138d6273ba8feb6e7578833cc330c0cd6461). Upstream's download
## server publishes binaries and their checksums but no source archive, so
## the digest below was computed over the archive downloaded from gitea.com,
## twice, with identical bytes (2026-12-10); the archive gitea.com serves for
## the commit id itself has the same digest. It wraps the tree in one `tea/`
## directory. Not built by `repro`. The same module download and `go build`
## flags, run by hand with go.dev's Go 1.26.10 (2026-12-10), produced a
## `tea` that reports `Version: 0.16.0 golang: 1.26.10 go-sdk: v1.2.0`.
##
## ## What the version pins
##
## 0.16.0, the version `packages/interfaces/tea` fetches as a release binary:
## an alternative realization of one package, not a second package.
##
## ## Build
##
## `go.mod` names the module `gitea.dev/tea` (not the older
## `code.gitea.io/tea`), with `go 1.26.0` and `toolchain go1.26.6`, and the
## main package at the module root. The build is pure Go: upstream releases
## with `CGO_ENABLED=0` and no build tags, which is what `go_package` does.
##
## The version is stamped the way upstream's Makefile and release
## configuration do it, through `gitea.dev/tea/modules/version`: `Version`
## (otherwise `development`) and `SDK`, the version of the `gitea.dev/sdk`
## module `go.mod` requires (v1.2.0), which `tea --version` reports beside it.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/te/tea/package.nix`) builds the same release with
## `buildGoModule` and the same `Version` and `SDK` ldflags; it also sets
## `Tags=nixpkgs` to label its build, which this recipe leaves empty as
## upstream's own release does, and it generates shell completions and a man
## page after the build. This recipe publishes the program only; `tea
## completion <shell>` and `tea man` produce both at run time. Neither
## nixpkgs nor Spack (which has no `tea` package) exposes a build option, so
## there is none to mirror.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside this archive, verified by `go mod download`; see
## `go_package`'s docstring.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TeaVersion* = "0.16.0"
  TeaSdkVersion* = "v1.2.0"
  TeaVersionPackage* = "gitea.dev/tea/modules/version"
  TeaLdflags* = "-X " & TeaVersionPackage & ".Version=" & TeaVersion &
    " -X " & TeaVersionPackage & ".SDK=" & TeaSdkVersion
    ## Passed to `go build` as is; the contract test reads it back.

package teaSource:
  versions:
    "0.16.0":
      sourceRevision = "v" & TeaVersion
      sourceUrl = "https://gitea.com/gitea/tea/archive/v" & TeaVersion &
        ".tar.gz"
      sourceRepository = "https://gitea.com/gitea/tea.git"

  fetch:
    url: "https://gitea.com/gitea/tea/archive/v0.16.0.tar.gz"
    sha256: "3c8523e551f576290c69fe6375208e0cb27d4fc1e48b29b13e02ca6ada851c05"
    # The archive wraps its tree in one `tea/` directory; one component of
    # strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. Its
    # `toolchain go1.26.6` line only asks a Go older than that to switch;
    # any 1.26 or newer builds it as is.
    "go >=1.26"

  config:
    discard

  executable tea:
    discard

  build:
    setCurrentOwningPackageOverride("teaSource")
    try:
      let pkg = go_package(
        binaryName = "tea",
        # `main.go` is at the module root.
        mainPackage = ".",
        ldflags = TeaLdflags,
      )
      discard pkg.executable("tea")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
