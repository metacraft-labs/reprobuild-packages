## toilet built from its upstream release tarball.
##
## toilet prints text in large characters made of smaller ones, like
## figlet, and adds colour filters (`--gay`, `--metal`) and output formats
## (`-E` for HTML, SVG, IRC and ANSI) through libcaca. It reads figlet's
## `.flf` fonts and its own `.tlf` fonts, which it installs into
## `share/figlet`, the directory figlet reads.
##
## ## Source and digest
##
## 0.3 is upstream's newest release. caca.zoy.org serves it only over plain
## HTTP; the fetch verifies it against the SHA-256 below. Upstream publishes
## no checksum: the digest was computed over the bytes downloaded from that
## URL when this recipe was written (2026-12-10, 864,880 bytes), and it is
## the digest Nixpkgs records for the same file.
##
## Build status: built in the cloud sandbox (V2).
##
## ## Configuration
##
## As Nixpkgs builds it: the release's generated `configure`, which finds
## libcaca (0.99.beta18 or later) through pkg-config, and no options; the
## project has no feature switches. Spack has no toilet package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ToiletVersion* = "0.3"
  ToiletSourceUrl* =
    "http://caca.zoy.org/raw-attachment/wiki/toilet/toilet-" &
      ToiletVersion & ".tar.gz"
  ToiletSourceHash* =
    "89d4b530c394313cc3f3a4e07a7394fa82a6091f44df44dfcd0ebcb3300a81de"
  ToiletSourceRepository* = "https://github.com/cacalabs/toilet"
  ToiletNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  ToiletBuildDeps* = [
    "libcaca",
  ]

package toiletSource:
  versions:
    "0.3":
      sourceRevision = ToiletVersion
      sourceUrl = ToiletSourceUrl
      sourceRepository = ToiletSourceRepository

  fetch:
    url: ToiletSourceUrl
    sha256: ToiletSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## What the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## `configure` finds libcaca through `caca.pc`.
    "pkg-config"

  buildDeps:
    "libcaca"

  config:
    discard

  executable toilet:
    ## `bin/toilet`; its fonts go to `share/figlet`.
    discard

  build:
    setCurrentOwningPackageOverride("toiletSource")
    try:
      let pkg = autotools_package(srcDir = "./src")
      discard pkg.executable("toilet")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libcaca"
