## hdparm built from its upstream release tarball.
##
## hdparm reads and sets SATA/IDE (and SCSI/ATA-passthrough) disk
## parameters: identification, power management, write cache, security
## erase, and the `-t`/`-T` read-timing tests.
##
## ## Source and digest
##
## Version 9.65, upstream's latest release, from the SourceForge file area.
## SourceForge publishes an MD5 (`6d6d039d61ec995b1ec72ddce0b1853b`) and a
## SHA-1 (`3bc0916493f2f485c6371ec0fd16418d0e1fa636`) for the file, and the
## tarball downloaded for this recipe (2026-12-10, 140,425 bytes)
## matches both. The SHA-256 below was computed over those bytes; nixpkgs'
## `fetchurl` of the same file pins the same digest.
##
## Build status: not built with `repro` (no V2 run). The build commands this
## recipe drives were run by hand with the same variables, against the pinned
## source, on Linux x86_64 (2026-12-10): `hdparm -V` printed `hdparm v9.65`.
##
## ## Build shape
##
## A plain Makefile with no configure step. nixpkgs sets `sbindir` and
## `manprefix`; the recipe does the same, with the program in `usr/bin` as
## this catalog's other system tools install it. The Makefile strips the
## binary as it links it; `STRIP=true` leaves stripping to the install
## mirror instead, as the catalog's other plain-Makefile recipes do.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HdparmVersion* = "9.65"
  HdparmSourceUrl* =
    "https://downloads.sourceforge.net/project/hdparm/hdparm/hdparm-" &
      HdparmVersion & ".tar.gz"
  HdparmSourceHash* =
    "d14929f910d060932e717e9382425d47c2e7144235a53713d55a94f7de535a4b"
  HdparmSourceRepository* = "https://sourceforge.net/projects/hdparm/"
  HdparmMakeVars* = [
    "sbindir=/usr/bin",
    "manprefix=/usr",
    "STRIP=true",
  ]
  HdparmNativeBuildDeps* = [
    "make",
    "gcc >=11",
  ]

package hdparmSource:
  versions:
    "9.65":
      sourceRevision = HdparmVersion
      sourceUrl = HdparmSourceUrl
      sourceRepository = HdparmSourceRepository

  fetch:
    url: HdparmSourceUrl
    sha256: HdparmSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"

  config:
    discard

  executable hdparm:
    ## `usr/bin/hdparm` and its section-8 man page.
    discard

  build:
    setCurrentOwningPackageOverride("hdparmSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @HdparmMakeVars,
        skipConfigure = true)
      discard pkg.executable("hdparm")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
