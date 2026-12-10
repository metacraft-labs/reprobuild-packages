## ioping built from its upstream 1.3 release.
##
## ioping measures the I/O latency of a disk or file system the way ping
## measures a network's: it issues small requests against a file, directory
## or block device and reports how long each one took.
##
## Upstream tags releases on GitHub and publishes no tarball or checksum of
## its own. GitHub's archive host did not answer from the sandbox this recipe
## was written in, so the fetch pins the Fedora lookaside cache's copy of the
## `v1.3` tag archive, which that cache keeps at a path named by its SHA-512.
## The SHA-256 below was computed from bytes downloaded here. Debian records
## the same SHA-256 for `ioping_1.3.orig.tar.gz` in `ioping_1.3-1.dsc`, and
## Gentoo's distfile is the same file.
##
## Status: built in the cloud sandbox (V2).
##
## The project ships a plain Makefile and no configure step. As in Nixpkgs
## (`pkgs/by-name/io/ioping/package.nix`), make runs with `PREFIX=/usr`; the
## default target builds `ioping`, and `install` copies it and its manual
## page with `mkdir` and `install`. The Makefile reads its version from
## `ioping.c` with sed, and asks git only when the build directory holds a
## `.git`, which a release tree does not. Nixpkgs and Spack offer no build
## options for ioping, so this recipe has none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IopingVersion* = "1.3"
  IopingSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/ioping/ioping-1.3.tar.gz/" &
      "sha512/52ca9596d0d54a02e58e40b777d31b44a3f10fd45b76d25ab491f7e6d126" &
      "dfb9c4205c9b427b69bdc2012282ec8c5846db964d420913f4d91fa5101baa99089d/" &
      "ioping-1.3.tar.gz"
  IopingSourceHash* =
    "7aa48e70aaa766bc112dea57ebbe56700626871052380709df3a26f46766e8c8"
  IopingSourceRepository* = "https://github.com/koct9i/ioping"
  IopingMakeVars* = [
    "PREFIX=/usr",
  ]
  IopingNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "coreutils",
  ]

package iopingSource:
  versions:
    "1.3":
      sourceRevision = "v" & IopingVersion
      sourceUrl = IopingSourceUrl
      sourceRepository = IopingSourceRepository

  fetch:
    url: IopingSourceUrl
    sha256: IopingSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile reads the version from `ioping.c` with sed.
    "sed"
    ## `make install` creates the staged directories with `mkdir -p` and
    ## copies the binary and manual page with `install`.
    "coreutils"

  buildDeps:
    discard

  config:
    discard

  executable ioping:
    ## `/usr/bin/ioping`, with `ioping.1` beside it under `share/man/man1`.
    discard

  build:
    setCurrentOwningPackageOverride("iopingSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @IopingMakeVars,
        skipConfigure = true)
      discard pkg.executable("ioping")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
