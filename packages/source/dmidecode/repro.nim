## dmidecode built from its upstream release tarball.
##
## dmidecode decodes the firmware's DMI (SMBIOS) tables: the machine's
## vendor and model, BIOS version, board, memory slots and serial numbers.
## On x86 the build also produces `biosdecode`, `ownership` and `vpddecode`.
##
## ## Source and digest
##
## Version 3.7, upstream's latest release, from the GNU Savannah download
## area. Upstream signs each tarball (`dmidecode-3.7.tar.xz.sig`) but
## publishes no checksum. The SHA-256 below was computed over the tarball
## downloaded for this recipe (2026-12-10, 74,700 bytes); nixpkgs' `fetchurl`
## of the same URL pins the same digest.
##
## Build status: not built with `repro` (no V2 run). The build commands this
## recipe drives were run by hand with the same variables, against the pinned
## source, on Linux x86_64 (2026-12-10): `dmidecode --version` printed `3.7`;
## the install held the four programs, their man pages and their completions.
##
## ## Build shape
##
## A plain Makefile with no configure step. The variables follow nixpkgs
## (`prefix`), with the programs in `usr/bin` (`sbindir`), as this catalog's
## other system tools install them. Upstream installs the bash completions
## only when `compdir` already exists on the build host (the test ignores
## `DESTDIR`), so whether they were installed would depend on the machine
## that built the package; the recipe names the directory and makes the
## install unconditional. `make install` neither strips nor needs root.
## `MACHINE` comes from `uname -m`, as upstream decides which of the x86-only
## programs to build from it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DmidecodeVersion* = "3.7"
  DmidecodeSourceUrl* =
    "https://download.savannah.gnu.org/releases/dmidecode/dmidecode-" &
      DmidecodeVersion & ".tar.xz"
  DmidecodeSourceHash* =
    "2c3aed12c85a1e6a9410d406d5e417c455466dc1bc7c89278bb32cf7cad91e8a"
  DmidecodeSourceRepository* =
    "https://https.git.savannah.gnu.org/git/dmidecode.git"
  DmidecodeMakeVars* = [
    "prefix=/usr",
    "sbindir=/usr/bin",
    "compdir=/usr/share/bash-completion/completions",
  ]
  ## Install the completions whatever the build host has under `compdir`.
  DmidecodeSrcPatches* = [
    "sed -i 's|if \\[ -d $(compdir) \\] ; then|if true ; then|' ./src/Makefile",
  ]
  DmidecodeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "uname",
  ]

package dmidecodeSource:
  versions:
    "3.7":
      sourceRevision = "dmidecode-3-7"
      sourceUrl = DmidecodeSourceUrl
      sourceRepository = DmidecodeSourceRepository

  fetch:
    url: DmidecodeSourceUrl
    sha256: DmidecodeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The source patch below edits the Makefile.
    "sed"
    ## The Makefile reads `MACHINE` from `uname -m`.
    "uname"

  config:
    discard

  executable dmidecode:
    ## `usr/bin/dmidecode`, beside `biosdecode`, `ownership` and `vpddecode`
    ## on x86, their man pages and bash completions.
    discard

  build:
    setCurrentOwningPackageOverride("dmidecodeSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DmidecodeMakeVars,
        skipConfigure = true,
        srcPatches = @DmidecodeSrcPatches)
      discard pkg.executable("dmidecode")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
