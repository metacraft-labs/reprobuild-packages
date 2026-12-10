## sdparm built from its upstream release source.
##
## sdparm lists and changes SCSI disk mode pages and VPD pages, and sends
## simple commands such as start, stop, eject and sync cache to SCSI, SATA,
## USB and NVMe devices.
##
## Version 1.12 is the latest upstream release. Upstream publishes no
## checksums. The SHA-256 below is of the source tarball downloaded for this
## recipe; Nixpkgs and Debian record the same digest. The URL is plain HTTP
## because the host's HTTPS certificate has expired; the digest pins the
## bytes either way.
##
## Build status: built in the cloud sandbox (V2); `sdparm --version` ran.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/sdparm/package.nix` at
## c96e97a94b23cbc6535fa60c6c2cd363ceb1246f. Spack has no sdparm package
## (spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6). Nixpkgs passes
## no options, so upstream's defaults stand: full SCSI sense strings, NVMe
## support and the fast byte-order code stay on, debugging stays off. The
## recipe keeps those defaults. It differs from Nixpkgs in one flag:
##
## * `--disable-libsgutils` builds sdparm against the copy of sg3_utils'
##   library in its own tree. Without it configure links an installed
##   `libsgutils2` when it finds one, so the result would depend on the
##   build host. Nixpkgs gets the bundled copy only because it provides no
##   sg3_utils.
##
## `--disable-dependency-tracking` is what the Nixpkgs builder adds to every
## configure script that accepts it.
##
## The helper scripts `sas_disk_blink` and `scsi_ch_swp` start with
## `#!/bin/bash`; the recipe does not declare bash as a runtime dependency.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SdparmVersion* = "1.12"
  SdparmSourceUrl* =
    "http://sg.danny.cz/sg/p/sdparm-" & SdparmVersion & ".tar.xz"
  SdparmSourceHash* =
    "c4c9efafdbeb662e2f9712707ec490932bd4d010bb1129ae7a99526546eeadbe"
  SdparmSourceRepository* = "https://github.com/doug-gilbert/sdparm"
    ## Upstream's mirror of its Subversion repository.
  SdparmConfigureOptions* = [
    "--disable-dependency-tracking",
    "--disable-libsgutils",
  ]
  SdparmNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "diff",
  ]

package sdparmSource:
  versions:
    "1.12":
      sourceRevision = SdparmVersion
      sourceUrl = SdparmSourceUrl
      sourceRepository = SdparmSourceRepository

  fetch:
    url: SdparmSourceUrl
    sha256: SdparmSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The release tarball ships its generated `configure`.
    "make"
    "gcc >=11"
    ## `config.status` writes the Makefiles with awk, and configure
    ## compares files with diff.
    "awk"
    "diff"

  config:
    discard

  executable sdparm:
    ## `/usr/bin/sdparm`, its helper scripts and manual pages.
    discard

  build:
    setCurrentOwningPackageOverride("sdparmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @SdparmConfigureOptions)
      discard pkg.executable("sdparm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
