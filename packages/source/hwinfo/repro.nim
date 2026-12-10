## hwinfo built from its upstream tagged source.
##
## hwinfo is openSUSE's hardware detection tool and library (libhd). It
## probes buses, devices and firmware tables and reports CPUs, memory,
## storage, network, graphics and monitors.
##
## Version 26.0 is the latest upstream tag. Upstream publishes tags only, with
## no release assets or checksums. The fetch takes GitHub's archive of the
## tag from Fedora's lookaside cache, which keeps every source Fedora has
## packaged at a URL that names the file's SHA-512. The SHA-256 below was
## computed from that download. Its SHA-512 is the one in Fedora's `sources`
## file for hwinfo 26.0, and it unpacks to the tagged commit's tree.
##
## Build status: built in the cloud sandbox (V2); `hwinfo --cpu` ran.
##
## Prior art: Nixpkgs `pkgs/by-name/hw/hwinfo/package.nix` at
## c96e97a94b23cbc6535fa60c6c2cd363ceb1246f. Spack has no hwinfo package
## (spack-packages 6421b5b7866b8e356568a1fa2b7f83634cb27cb6). Neither exposes
## a build option to mirror. As in Nixpkgs, the recipe:
##
## * removes `git2log` and writes `VERSION`. Without a git checkout upstream's
##   Makefile cannot compute the version, and `git2log` would read the git
##   repository that holds this recipe instead;
## * runs `flex` where the ISDN database Makefile calls `lex`;
## * links libuuid and libx86emu;
## * builds serially (Nixpkgs sets `enableParallelBuilding = false`),
##   because upstream's subdirectory rules race under `-j`. Besides
##   `makeJobs = 1`, the recipe marks `Makefile.common`, which every
##   Makefile includes, `.NOTPARALLEL`: the build engine gives make its
##   `-j` width on the command line, which overrides `MAKEFLAGS`;
## * passes `LIBDIR` and `CC`.
##
## Where it differs from Nixpkgs:
##
## * It keeps upstream's `/usr` prefix, with the programs in `/usr/sbin` as
##   gdisk and cryptsetup do, and sets `LIBDIR=/usr/lib` instead of
##   upstream's `lib64`. Nixpkgs moves everything to `/` and `/bin`.
## * It keeps upstream's tool paths (`/sbin/modprobe`, `/sbin/rmmod`,
##   `/usr/bin/udevadm`) and data path (`/usr/share/hwinfo`). Nixpkgs points
##   them at kmod and systemd in the store. hwinfo runs these tools only for
##   some probes, so the recipe declares neither kmod nor systemd.
## * It keeps upstream's PCI and USB ID tables. Nixpkgs replaces them with
##   systemd's, which would make this build depend on systemd's source.
## * It builds the helper programs `check_hd` and `isdn_cdb` with the target
##   compiler. Nixpkgs builds them with the build machine's compiler first,
##   which matters only when cross-compiling.
## * It does not declare perl's XML::Writer or XML::Parser. They serve only
##   `convert_hd`, a maintenance script that upstream installs for
##   converting ID tables and that neither the build nor hwinfo runs.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HwinfoVersion* = "26.0"
  HwinfoSourceRepository* = "https://github.com/openSUSE/hwinfo"
  HwinfoSourceSha512* =
    "243ee67863b0b7d8cc4f14ba3dfe41a0e05064d257813e4ad9ec094613812b28" &
      "94509d14124007b440ccad5a2ffe0317864ad1e643dd1b1f12d529015e1da10b"
    ## Fedora's record of GitHub's `hwinfo-26.0.tar.gz`.
  HwinfoSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/rpms/hwinfo/hwinfo-" &
      HwinfoVersion & ".tar.gz/sha512/" & HwinfoSourceSha512 &
      "/hwinfo-" & HwinfoVersion & ".tar.gz"
  HwinfoSourceHash* =
    "7774b23bc271a15b8db8f90b7c92ab0409c781a794163c0eb372c96a9c7fc293"
  HwinfoSourcePatches* = [
    "rm -f ./src/git2log",
    "printf '%s\\n' " & HwinfoVersion & " > ./src/VERSION",
    # Anchored on the leading tab, so a second run leaves `flex` alone.
    "sed -i 's/^\\tlex isdn_cdb\\.lex$/\\tflex isdn_cdb.lex/' " &
      "./src/src/isdn/cdb/Makefile",
    "grep -q '^.flex isdn_cdb\\.lex$' ./src/src/isdn/cdb/Makefile",
    # Every Makefile includes Makefile.common, so each make runs serially
    # whatever `-j` it is given. Appended once.
    "grep -qx '.NOTPARALLEL:' ./src/Makefile.common || " &
      "printf '\\n.NOTPARALLEL:\\n' >> ./src/Makefile.common",
  ]
  HwinfoMakeVars* = [
    "LIBDIR=/usr/lib",
    "CC=gcc",
  ]
  HwinfoNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "binutils",
    "flex",
    "perl",
    "sed",
    "grep",
    "cut",
  ]
  HwinfoBuildDeps* = [
    "libx86emu",
    "util-linux",
  ]

package hwinfoSource:
  versions:
    "26.0":
      sourceRevision = HwinfoVersion
      sourceUrl = HwinfoSourceUrl
      sourceRepository = HwinfoSourceRepository

  fetch:
    url: HwinfoSourceUrl
    sha256: HwinfoSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The library rules call `ar` directly.
    "binutils"
    ## The ISDN card database is generated from a lex scanner.
    "flex"
    ## `make install` edits the installed `hd.h` with `perl -pi`.
    "perl"
    ## The source preparation step edits a Makefile with sed and checks the
    ## edit with grep. The Makefiles read the version with cut and write
    ## `hwinfo.pc` with sed.
    "sed"
    "grep"
    "cut"

  buildDeps:
    ## libx86emu runs the video BIOS for the VESA and monitor probes on x86.
    "libx86emu"
    ## util-linux provides libuuid.
    "util-linux"

  config:
    discard

  executable hwinfo:
    ## `/usr/sbin/hwinfo`.
    discard

  library libHd:
    ## `libhd.so.26`, `hd.h` and `hwinfo.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("hwinfoSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @HwinfoMakeVars,
        skipConfigure = true,
        makeJobs = 1,
        srcPatches = @HwinfoSourcePatches)
      discard pkg.executable("hwinfo")
      discard pkg.library("libHd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libx86emu"
    "util-linux"
