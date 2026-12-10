## sg3_utils built from its upstream release tarball.
##
## sg3_utils sends SCSI, SATA (through SAT) and NVMe commands to storage
## devices through the Linux sg, bsg and block pass-through interfaces:
## `sg_inq`, `sg_vpd`, `sg_readcap`, `sg_scan`, `sg_map`, `sginfo` and 69
## more, the `libsgutils2` library with its `<scsi/sg_*.h>` headers,
## and the `rescan-scsi-bus.sh` and `scsi_*` helper scripts.
##
## Source: the release tarball on upstream's site, sg.danny.cz. Upstream
## publishes no checksum or signature, so the SHA-256 below was computed over
## the bytes downloaded on 2026-12-10; it equals the hash Nixpkgs records for
## the same tarball. The site's HTTPS certificate had expired on that date,
## so the tarball is fetched over plain HTTP and its integrity rests on that
## pinned hash.
##
## Build: the tarball carries `configure.ac` but no generated `configure`,
## so the build regenerates it with `autoreconf -fi` first, as Nixpkgs does
## (`autoreconfHook`), then runs the default configure. Nixpkgs exposes no
## build options, and Spack has no sg3_utils package. Nixpkgs' one patch
## points `rescan-scsi-bus.sh` at its store prefix; with the `/usr` prefix
## here the script's `/usr/bin/sg_*` paths are already right.
##
## Built in the cloud sandbox (V2) on 2026-12-10, with `repro build` taking
## its tools from PATH and the kernel headers from their source recipe:
## `sg_inq`, `sg_vpd` and `sg_readcap` answer `--version`, `sg_scan` exits
## normally with no devices present, and `libsgutils2-1.49.so.2` is
## installed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sg3UtilsVersion* = "1.49"
  Sg3UtilsSourceUrl* =
    "http://sg.danny.cz/sg/p/sg3_utils-" & Sg3UtilsVersion & ".tgz"
  Sg3UtilsSourceHash* =
    "84ba5095108dd97cfb554d7b38721f2aa2b43fc1f93cf82abd6efe4c9da220a7"
  Sg3UtilsSourceRepository* = "https://github.com/doug-gilbert/sg3_utils"
  Sg3UtilsNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "autoconf",
    "automake",
    "libtool",
    "m4",
    "make",
    "gcc >=11",
    "linux-headers",
  ]
  Sg3UtilsRuntimeDeps* = [
    "bash",
  ]
  Sg3UtilsExecutables* = [
    "sg_inq", "sg_vpd", "sg_readcap", "sg_scan", "sg_map", "sginfo",
  ]

package sg3UtilsSource:
  versions:
    "1.49":
      sourceRevision = "release-" & Sg3UtilsVersion
      sourceUrl = Sg3UtilsSourceUrl
      sourceRepository = Sg3UtilsSourceRepository

  fetch:
    url: Sg3UtilsSourceUrl
    sha256: Sg3UtilsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Helpers the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    ## `configure` is generated from `configure.ac` before the build.
    "autoconf"
    "automake"
    "libtool"
    "m4"
    "make"
    "gcc >=11"
    ## The pass-through code compiles against the kernel's SCSI, bsg and
    ## block UAPI (`<linux/bsg.h>`, `<linux/major.h>`, `<linux/hdreg.h>`).
    "linux-headers"

  config:
    discard

  library libsgutils2:
    ## `libsgutils2-1.49.so.2` and the headers under `include/scsi`.
    discard

  executable sg_inq:
    discard

  executable sg_vpd:
    discard

  executable sg_readcap:
    discard

  executable sg_scan:
    discard

  executable sg_map:
    discard

  executable sginfo:
    discard

  build:
    setCurrentOwningPackageOverride("sg3UtilsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        patchHardcodedFile = true)
      discard pkg.library("libsgutils2")
      for tool in Sg3UtilsExecutables:
        discard pkg.executable(tool)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `rescan-scsi-bus.sh` and the `scsi_*` helper scripts are Bash
    ## scripts.
    "bash"
