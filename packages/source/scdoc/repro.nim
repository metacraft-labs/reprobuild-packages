## scdoc built from its upstream 1.11.5 release.
##
## scdoc renders scdoc markup into roff man pages. It is a single C99
## program with no dependencies beyond libc, driven by upstream's plain
## Makefile: there is no configure step. `make` builds `scdoc` and then
## runs the freshly built binary (`HOST_SCDOC=./scdoc`) over `scdoc.1.scd`
## and `scdoc.5.scd`, so the package's own man pages need no other tool;
## `make install` installs `bin/scdoc`, both man pages and
## `share/pkgconfig/scdoc.pc` under `PREFIX`.
##
## Source: upstream publishes tags only, as git.sr.ht tag archives
## (`https://git.sr.ht/~sircmpwn/scdoc/archive/1.11.5.tar.gz`), and no
## checksums. That endpoint answered HTTP 502 when this recipe was
## written, so the fetch pins Debian's unmodified `scdoc_1.11.5.orig.tar.xz`
## by the SHA-256 that Debian publishes for it in `scdoc_1.11.5-1.dsc`.
## The bytes downloaded from deb.debian.org matched that digest, and the
## unpacked tree is file-for-file identical to upstream tag 1.11.5
## (commit 24be30ef17d5ca0162f11b35258c8fa2413d556a), as cloned from
## git.sr.ht.
##
## Prior art: nixpkgs `pkgs/by-name/sc/scdoc/package.nix` builds the same
## tag with `makeFlags = [ "PREFIX=$out" ]`, no inputs and no patches, and
## overrides `HOST_SCDOC` only when cross-compiling. Spack has no scdoc
## package. This recipe passes `PREFIX=/usr`, the catalog's prefix, and
## keeps upstream's `HOST_SCDOC`.
##
## Status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ScdocVersion* = "1.11.5"
  ScdocUpstreamCommit* = "24be30ef17d5ca0162f11b35258c8fa2413d556a"
  ScdocSourceUrl* =
    "https://deb.debian.org/debian/pool/main/s/scdoc/scdoc_" &
      ScdocVersion & ".orig.tar.xz"
  ScdocSourceHash* =
    "f494b538e1d92490026a9cdd40b58e3025553e69dd524f3f12befd6fb1e3ed27"
  ScdocSourceRepository* = "https://git.sr.ht/~sircmpwn/scdoc"
  ScdocMakeVars* = [
    "PREFIX=/usr",
  ]
  ScdocNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "install-file",
  ]

package scdocSource:
  versions:
    "1.11.5":
      sourceRevision = ScdocVersion
      sourceUrl = ScdocSourceUrl
      sourceRepository = ScdocSourceRepository

  fetch:
    url: ScdocSourceUrl
    sha256: ScdocSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## Upstream compiles with `-std=c99 -pedantic -Wall -Wextra -Werror`.
    "gcc >=11"
    ## The Makefile writes `scdoc.pc` from `scdoc.pc.in` with sed.
    "sed"
    ## `make install` runs install(1), which the standard library names
    ## `install-file`.
    "install-file"

  config:
    discard

  executable scdoc:
    ## `bin/scdoc`, with `scdoc.1`, `scdoc.5` and `scdoc.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("scdocSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @ScdocMakeVars,
        skipConfigure = true)
      discard pkg.executable("scdoc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
