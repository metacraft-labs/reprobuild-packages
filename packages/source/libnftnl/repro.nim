## libnftnl built from its upstream release tarball.
##
## libnftnl is the netfilter project's userspace library for the nf_tables
## netlink API: it builds and parses the tables, chains, rules, sets and
## expressions that iptables' nftables backend (`iptables-nft`) and the `nft`
## tool send to the kernel. It is built on libmnl.
##
## The fetch pins the release tarball from netfilter.org by its SHA-256,
## which agrees with the `.sha256sum` file netfilter.org publishes beside it
## and with the hash Nixpkgs records for 1.3.2; the tarball's detached
## signature verifies against the Netfilter Core Team key that signed it.
##
## The 1.3 series has no optional features (the JSON parser of older
## releases is gone and its `configure.ac` declares no `--with`/`--enable`
## switch), so Nixpkgs, Spack and this recipe expose no options. The only
## dependency is `libmnl >= 1.0.4`, found through pkg-config. The kernel
## UAPI headers it needs (`linux/netfilter/nf_tables.h` and friends) are
## shipped in the tarball under `include/linux`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibnftnlVersion* = "1.3.2"
  LibnftnlSourceUrl* =
    "https://www.netfilter.org/projects/libnftnl/files/libnftnl-" &
      LibnftnlVersion & ".tar.xz"
  LibnftnlSourceHash* =
    "c97abc3409f8fa396b4462b2bb7f147a3a47a4ddc97cfa0b2f18890c9cfde8b0"
  LibnftnlSourceRepository* = "https://git.netfilter.org/libnftnl"
  LibnftnlConfigureOptions* = [
    "--disable-static",
  ]
  LibnftnlNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
    "pkg-config",
  ]
  LibnftnlBuildDeps* = [
    "libmnl >=1.0.4",
    "linux-headers >=4.19",
  ]
  LibnftnlRuntimeDeps* = [
    "libmnl >=1.0.4",
  ]

package libnftnlSource:
  versions:
    "1.3.2":
      sourceRevision = "libnftnl-" & LibnftnlVersion
      sourceUrl = LibnftnlSourceUrl
      sourceRepository = LibnftnlSourceRepository

  fetch:
    url: LibnftnlSourceUrl
    sha256: LibnftnlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure and libtool edit and search text with these.
    "sed"
    "grep"
    ## configure finds libmnl through pkg-config.
    "pkg-config"

  buildDeps:
    ## `configure.ac`: `PKG_CHECK_MODULES([LIBMNL], [libmnl >= 1.0.4])`.
    "libmnl >=1.0.4"
    "linux-headers >=4.19"

  config:
    discard

  library libNftnl:
    ## `libnftnl.so.11`, the `libnftnl/*.h` headers and `libnftnl.pc`
    ## (which lists libmnl under `Requires.private`).
    discard

  build:
    setCurrentOwningPackageOverride("libnftnlSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibnftnlConfigureOptions)
      discard pkg.library("libNftnl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libmnl >=1.0.4"
