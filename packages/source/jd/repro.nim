## `jd` from source: diffs and patches JSON and YAML values.
##
## One command, pure Go, cgo off: the `from-source-go` shape as `shfmt`
## uses it.
##
## ## Source and digest
##
## 2.5.0, from the GitHub tag archive: upstream's releases carry binaries
## only. Upstream publishes no checksum for the tag archive. The SHA-256
## below was computed over bytes downloaded on 2026-12-10 from MacPorts'
## distfiles mirror of this same archive
## (`https://distfiles.macports.org/go/jd-2.5.0.tar.gz`, 2,277,190 bytes),
## because GitHub's archive host did not answer from the machine the digest
## was taken on. It equals the SHA-256 and size MacPorts' `jd` Portfile
## records for the GitHub tag archive, and
## `git archive --format=tar --prefix=jd-2.5.0/ v2.5.0 | gzip -cn` over the
## upstream tag reproduces the same bytes.
##
## ## Build
##
## The tree holds two modules. The root, `github.com/josephburnett/jd`
## (`go 1.24.0`), is the deprecated v1 command; the maintained command is
## package `jd` of the nested module `github.com/josephburnett/jd/v2` in
## `v2/`, which the root's `go.mod` replaces with `./v2`. Upstream's
## Makefile and Nixpkgs (`pkgs/by-name/jd/jd-diff-patch/package.nix`,
## `sourceRoot` set to `v2`) build it from inside `v2/`. `go_package` runs
## from the extracted root, so this recipe names the command by import
## path, `github.com/josephburnett/jd/v2/jd`, and the root module resolves
## it through that replacement: the same source and the same selected
## dependency (`go.yaml.in/yaml/v3` v3.0.4), with the closure pinned by the
## root `go.sum`. The version is a constant in `v2/jd/main.go`, so no `-X`
## stamp is needed.
##
## Upstream's release binaries add `-tags include_web`, which embeds a web
## UI built to WebAssembly from files the tag does not contain; Nixpkgs
## leaves it out, and so does this recipe. Nixpkgs exposes no feature
## arguments and Spack has no package, so no options are mirrored.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with Go 1.27.4 on 2026-12-10, whose `jd -version` reports `jd version
## 2.5.0`. GitHub's archive host did not answer there, so the fetch step
## checked an archive placed from the mirror above against this digest
## instead of downloading it; the URL itself is still to be fetched once.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JdVersion* = "2.5.0"
  JdSourceUrl* = "https://github.com/josephburnett/jd/archive/refs/tags/v" &
    JdVersion & ".tar.gz"
  JdSourceSha256* =
    "f4d141122ad91d1e7628e9cfee95ca183113e144872cce61f6d3d56449efa19b"
  JdMainPackage* = "github.com/josephburnett/jd/v2/jd"
    ## By import path: `./v2/jd` is outside the root module, because `v2/`
    ## has its own `go.mod`.

package jdSource:
  versions:
    "2.5.0":
      sourceRevision = "v" & JdVersion
      sourceUrl = JdSourceUrl
      sourceRepository = "https://github.com/josephburnett/jd.git"

  fetch:
    url: JdSourceUrl
    sha256: JdSourceSha256
    # The tag archive wraps its tree in `jd-2.5.0/`.
    extractStrip: 1

  nativeBuildDeps:
    # Both `go.mod` files declare `go 1.24.0`; cgo is off, so no C compiler
    # is involved.
    "go >=1.24"

  config:
    discard

  executable jd:
    discard

  build:
    setCurrentOwningPackageOverride("jdSource")
    try:
      let pkg = go_package(
        binaryName = "jd",
        mainPackage = JdMainPackage,
      )
      discard pkg.executable("jd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
