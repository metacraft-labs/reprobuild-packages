## libmnl built from its upstream release tarball.
##
## libmnl is the netfilter project's minimal netlink library: message
## building, attribute parsing and socket helpers that libnftnl, iptables'
## nftables backend and other netlink userspace build on.
##
## The fetch pins the release tarball from netfilter.org by its SHA-256,
## which agrees with the `.sha256sum` file netfilter.org publishes beside it
## and with Spack's `libmnl` 1.0.5 entry; the tarball's detached signature
## verifies against the Netfilter Core Team key that signed it.
##
## It is a plain autotools build with no optional dependencies. Nixpkgs and
## Spack pass no configure flags and expose no options, so this recipe has
## none either. `--disable-static` is upstream's own default
## (`AC_DISABLE_STATIC`), spelt out; `--without-doxygen` keeps configure from
## probing for a doxygen the build does not declare.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibmnlVersion* = "1.0.5"
  LibmnlSourceUrl* =
    "https://www.netfilter.org/projects/libmnl/files/libmnl-" &
      LibmnlVersion & ".tar.bz2"
  LibmnlSourceHash* =
    "274b9b919ef3152bfb3da3a13c950dd60d6e2bcd54230ffeca298d03b40d0525"
  LibmnlSourceRepository* = "https://git.netfilter.org/libmnl"
  LibmnlConfigureOptions* = [
    "--disable-static",
    "--without-doxygen",
  ]
  LibmnlNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
  ]
  LibmnlBuildDeps* = [
    "linux-headers >=4.19",
  ]

package libmnlSource:
  versions:
    "1.0.5":
      sourceRevision = "libmnl-" & LibmnlVersion
      sourceUrl = LibmnlSourceUrl
      sourceRepository = LibmnlSourceRepository

  fetch:
    url: LibmnlSourceUrl
    sha256: LibmnlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure and libtool edit and search text with these.
    "sed"
    "grep"

  buildDeps:
    ## The library is written against the netlink UAPI headers.
    "linux-headers >=4.19"

  config:
    discard

  library libMnl:
    ## `libmnl.so.0`, `libmnl/libmnl.h` and `libmnl.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libmnlSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibmnlConfigureOptions)
      discard pkg.library("libMnl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
