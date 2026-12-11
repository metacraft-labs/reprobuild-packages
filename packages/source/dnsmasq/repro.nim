## dnsmasq built from its upstream release tarball.
##
## dnsmasq is the small DNS forwarder and cache, DHCP/DHCPv6 server, router
## advertiser and TFTP server that NetworkManager's shared connections and
## libvirt's virtual networks start. Running it as a service belongs to the
## system configuration, not to this package, so the recipe stops at the
## installed files.
##
## ## Source and digest
##
## 2.93, the current release (the download index marks it `LATEST_IS_2.93`).
## Upstream publishes a PGP signature beside each tarball but no checksum,
## so the SHA-256 was computed over the `.tar.xz` downloaded on 2026-12-10,
## whose signature verified. It equals the digest Arch's PKGBUILD and
## nixpkgs record for the same file. Not built with `repro`: its make
## variables were run by hand in the cloud sandbox, where `dnsmasq --test`
## accepted a sample configuration with DNSSEC and DHCP.
##
## ## Build
##
## dnsmasq has no configure step: its Makefile is driven with variables,
## and features are compiled in with `COPTS` defines. `make install` depends
## on `all` and rebuilds the objects when `CFLAGS` or `COPTS` differ from the
## build's, so the same variables are passed to both. The Makefile reads the
## version from `VERSION` through `bld/get-version`, and keys its objects on
## an `md5sum` of the compile flags.
##
## Mirrors nixpkgs' `dnsmasq`: `BINDIR=/usr/bin` rather than upstream's
## `sbin`, DNSSEC on (nettle's `hogweed` and gmp) and D-Bus on (nixpkgs'
## `dbusSupport`, which NetworkManager's `dns=dnsmasq` mode needs),
## `trust-anchors.conf` installed under `usr/share/dnsmasq` for
## `--conf-file` with DNSSEC, and, with D-Bus on, upstream's bus policy
## `dbus/dnsmasq.conf` installed under `usr/share/dbus-1/system.d`, without
## which `--enable-dbus` cannot own `uk.org.thekelleys.dnsmasq` on the
## system bus. Spack's `dnsmasq` builds with no `COPTS`.
##
## Not mirrored, because the catalog has no recipe for the library each
## needs: nixpkgs' `HAVE_LIBIDN2` (libidn2), `HAVE_CONNTRACK`
## (libnetfilter_conntrack) and `HAVE_NFTSET` (libnftables). nixpkgs' lease
## tools (`dhcp_release`, `dhcp_lease_time`) are not built either.
##
## The version compiled in is read from `VERSION` by `bld/get-version`
## (`cat`, `sed`, `tr`, `grep`, `sort` and `head`; it asks `which git`
## only to detect a git checkout, which a release tarball is not), and
## `bld/pkg-wrapper` filters the `pkg-config` flags with `grep`, so those
## tools are declared too.
##
## Two configuration values mirror nixpkgs' feature set, with its defaults:
## `withDnssec` (`-DHAVE_DNSSEC`, on) and `withDbus` (`-DHAVE_DBUS`, on).
## Their libraries are declared either way: a configuration value cannot
## remove a build dependency here.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DnsmasqVersion* = "2.93"
  DnsmasqSourceUrl* =
    "https://thekelleys.org.uk/dnsmasq/dnsmasq-" & DnsmasqVersion & ".tar.xz"
  DnsmasqSourceHash* =
    "0c00d4e5c97c8306e5fb932b348b34269c9c29a0e7df0e8e82958b407092bc19"
  DnsmasqSourceRepository* = "https://thekelleys.org.uk/git/dnsmasq.git"
  DnsmasqWithDnssecConfigKey* = "package.dnsmasqSource.withDnssec"
  DnsmasqWithDbusConfigKey* = "package.dnsmasqSource.withDbus"
  DnsmasqNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "grep",
    "cat",
    "tr",
    "sort",
    "head",
    "cut",
    "md5sum",
    "uname",
  ]
  DnsmasqBuildDeps* = [
    "nettle >=3.7",
    "gmp >=6.2",
    "dbus >=1.12",
  ]
  DnsmasqInstallTrustAnchors* =
    "install -D -m 644 \"$REPRO_AUTOTOOLS_INSTALL_ROOT/../trust-anchors.conf\" " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/dnsmasq/trust-anchors.conf\""
    ## The install root is `<build tree>/out`, and the build tree is a copy
    ## of the source tree.
  DnsmasqInstallDbusPolicy* =
    "install -D -m 644 \"$REPRO_AUTOTOOLS_INSTALL_ROOT/../dbus/dnsmasq.conf\" " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/dbus-1/system.d/dnsmasq.conf\""
    ## The D-Bus policy that lets the daemon own its bus name; installed
    ## only with D-Bus on.

proc dnsmasqCopts*(withDnssec: bool = true; withDbus: bool = true): string =
  var defines: seq[string]
  if withDnssec:
    defines.add("-DHAVE_DNSSEC")
  if withDbus:
    defines.add("-DHAVE_DBUS")
  defines.join(" ")

proc dnsmasqPostInstallCommands*(withDbus: bool = true): seq[string] =
  result = @[DnsmasqInstallTrustAnchors]
  if withDbus:
    result.add(DnsmasqInstallDbusPolicy)

proc dnsmasqMakeVars*(withDnssec: bool = true; withDbus: bool = true):
    seq[string] =
  @[
    "PREFIX=/usr",
    "BINDIR=/usr/bin",
    "MANDIR=/usr/share/man",
    "COPTS=" & dnsmasqCopts(withDnssec, withDbus),
  ]

package dnsmasqSource:
  versions:
    "2.93":
      sourceRevision = "v" & DnsmasqVersion
      sourceUrl = DnsmasqSourceUrl
      sourceRepository = DnsmasqSourceRepository

  fetch:
    url: DnsmasqSourceUrl
    sha256: DnsmasqSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile asks pkg-config for nettle, hogweed and dbus-1.
    "pkg-config"
    ## `bld/get-version` and `bld/pkg-wrapper`.
    "sed"
    "grep"
    "cat"
    "tr"
    "sort"
    "head"
    ## The Makefile names its compile-flag witness by an md5 of the flags.
    "cut"
    "md5sum"
    "uname"

  buildDeps:
    ## DNSSEC validation: nettle's `hogweed` and `-lgmp`.
    "nettle >=3.7"
    "gmp >=6.2"
    ## The D-Bus control interface (`--enable-dbus`).
    "dbus >=1.12"

  config:
    withDnssec: bool = true
    withDbus: bool = true

  executable dnsmasq:
    discard

  build:
    setCurrentOwningPackageOverride("dnsmasqSource")
    try:
      let withDbus = readConfigurable[bool](DnsmasqWithDbusConfigKey)
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = dnsmasqMakeVars(
          withDnssec = readConfigurable[bool](DnsmasqWithDnssecConfigKey),
          withDbus = withDbus),
        skipConfigure = true,
        postInstallCommands = dnsmasqPostInstallCommands(withDbus))
      discard pkg.executable("dnsmasq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "nettle >=3.7"
    "gmp >=6.2"
    "dbus >=1.12"
