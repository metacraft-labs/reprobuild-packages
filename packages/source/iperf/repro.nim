## iperf 2 built from its upstream 2.2.2 release.
##
## iperf 2 measures the throughput, latency and jitter of a network path
## with TCP or UDP streams between a client and a server. It is the 2.x
## line maintained on SourceForge, not iperf 3, which is a separate project
## with an incompatible protocol.
##
## Upstream publishes release tarballs on SourceForge together with a
## `SHA256SUMS` file. The SHA-256 below is the one in
## `iperf-2.2.2-SHA256SUMS.txt`, and the bytes downloaded here match it;
## Fedora's source record names the same file by its SHA-512.
##
## Status: built in the cloud sandbox (V2).
##
## The release tarball ships the generated `configure` and `Makefile.in`, so
## no autotools bootstrap runs. As in Nixpkgs (`pkgs/by-name/ip/iperf2`),
## Debian and Arch, configure runs with `--enable-fastsampling`, which allows
## report intervals down to 100 microseconds and prints interval times with
## four decimals. Nixpkgs renames the command to `iperf2` and keeps `iperf`
## as a low-priority link so that iperf 3 can own that name; here `iperf` is
## the identity of iperf 2, so the command keeps upstream's name, as in
## Debian. Nixpkgs offers no override arguments and Spack's `iperf2` no
## variants, so this recipe has no build options.
##
## Upstream's configure replaces CFLAGS and CXXFLAGS with its own `-O2`, and
## the C++ sources make the link run through g++; `make install` installs
## only `bin/iperf` and `iperf.1`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IperfVersion* = "2.2.2"
  IperfSourceUrl* =
    "https://downloads.sourceforge.net/project/iperf2/iperf-" & IperfVersion &
      ".tar.gz"
  IperfSourceHash* =
    "4008e1dc7cdeb68605747e11e954a5b25f4646ab6d71207d979acec5de7d385a"
  IperfSourceRepository* = "https://git.code.sf.net/p/iperf2/code"
  IperfConfigureOptions* = [
    "--enable-fastsampling",
  ]
  IperfNativeBuildDeps* = [
    "awk",
    "diff",
    "make",
    "gcc >=11",
  ]

package iperfSource:
  versions:
    "2.2.2":
      sourceRevision = IperfVersion
      sourceUrl = IperfSourceUrl
      sourceRepository = IperfSourceRepository

  fetch:
    url: IperfSourceUrl
    sha256: IperfSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Used by the release configure script and config.status.
    "awk"
    "diff"
    "make"
    ## Nine of the sources are C++, and the link runs through g++.
    "gcc >=11"

  buildDeps:
    discard

  config:
    discard

  executable iperf:
    ## `/usr/bin/iperf`, with `iperf.1` under `share/man/man1`.
    discard

  build:
    setCurrentOwningPackageOverride("iperfSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @IperfConfigureOptions)
      discard pkg.executable("iperf")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
