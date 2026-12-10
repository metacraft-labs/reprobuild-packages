## lsscsi built from its upstream release tarball.
##
## lsscsi lists SCSI devices and hosts (and NVMe namespaces and
## controllers) from the information the kernel publishes in sysfs, with
## their device nodes, transports and identifiers. It reads `/sys` only, so
## on a system with no SCSI devices it prints nothing and exits normally.
## `--sysfsroot` and `--sysroot` point it at another sysfs or root.
##
## Source: lsscsi 0.32, the newest release tarball on upstream's site,
## sg.danny.cz, and the version Nixpkgs and Spack package. Upstream
## publishes no checksum or signature, so the SHA-256 below was computed over
## the bytes downloaded on 2026-12-10; it equals the hash Nixpkgs and Spack
## record for the same tarball. The site's HTTPS certificate had expired on
## that date, so the tarball is fetched over plain HTTP and its integrity
## rests on that pinned hash. Upstream has since tagged 0.33 (`r0.33`) in
## its git repository but publishes no 0.33 archive, and the autotools
## constructor fetches archives only, so this recipe stays on 0.32 until
## one appears.
##
## Build: the tarball ships its generated `configure` (Autoconf 2.70), which
## the build runs with the default options, as Nixpkgs and Spack
## (`AutotoolsPackage`) do; neither exposes build options. Nixpkgs rewrites
## `/usr` in the top-level `Makefile.in` to its store prefix; that file names
## no `/usr` path in 0.32, and the `/usr` prefix here needs no rewrite.
##
## Built in the cloud sandbox (V2) on 2026-12-10, with `repro build` taking
## its tools from PATH and the kernel headers from their source recipe:
## `lsscsi --version` reports release 0.32, and `lsscsi` exits normally with
## no output both on a sysfs with no SCSI bus and with `--sysfsroot` pointed
## at an empty directory.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LsscsiVersion* = "0.32"
  LsscsiSourceUrl* =
    "http://sg.danny.cz/scsi/lsscsi-" & LsscsiVersion & ".tgz"
  LsscsiSourceHash* =
    "0a800e9e94dca2ab702d65d72777ae8cae078e3d74d0bcbed64ba0849e8029a1"
  LsscsiSourceRepository* = "https://github.com/doug-gilbert/lsscsi"
  LsscsiNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "linux-headers",
  ]

package lsscsiSource:
  versions:
    "0.32":
      sourceRevision = "r" & LsscsiVersion
      sourceUrl = LsscsiSourceUrl
      sourceRepository = LsscsiSourceRepository

  fetch:
    url: LsscsiSourceUrl
    sha256: LsscsiSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Helpers the shipped `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## `<linux/major.h>` and `<linux/limits.h>`.
    "linux-headers"

  config:
    discard

  executable lsscsi:
    discard

  build:
    setCurrentOwningPackageOverride("lsscsiSource")
    try:
      let pkg = autotools_package(srcDir = "./src")
      discard pkg.executable("lsscsi")
    finally:
      clearCurrentOwningPackageOverride()
