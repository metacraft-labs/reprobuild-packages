## dnsmasq built from its upstream release tarball.
##
## dnsmasq is a small DNS forwarder and DHCP/router-advertisement server.
## Container runtimes run one per bridge to hand out addresses and names:
## LXC's `lxc-net` starts it on `lxcbr0`, and Android container runtimes do
## the same for their guest network.
##
## The fetch pins the `.tar.xz` release from thekelleys.org.uk by its
## SHA-256, which agrees with the hash Nixpkgs records for 2.93; the
## tarball's detached signature verifies against Simon Kelley's release key.
##
## ## Build
##
## dnsmasq has no configure script: features are compile-time `HAVE_*`
## macros passed in `COPTS`, and the Makefile asks pkg-config for the flags of
## each library a macro turns on. The recipe drives that Makefile directly,
## with `PREFIX=/usr`, so the daemon lands in `/usr/sbin/dnsmasq` and its
## manual in `/usr/share/man/man8`. Upstream's `install` target installs
## only those two; a `repro_install` target appended to the Makefile runs it
## and then installs the data files the enabled features read (below).
##
## ## Configuration
##
## Nixpkgs builds with `-DHAVE_DNSSEC -DHAVE_LIBIDN2`, adds `-DHAVE_DBUS`
## through its `dbusSupport` argument (on by default on Linux), and adds
## `-DHAVE_CONNTRACK -DHAVE_NFTSET` on Linux. Spack builds upstream's
## defaults with no options. This recipe mirrors Nixpkgs' defaults where the
## catalog carries the library, as two configurables:
##
##   * `dnssec` (default on): DNSSEC validation, linked against nettle's
##     libhogweed and GMP. The trust anchors file is installed as
##     `/usr/share/dnsmasq/trust-anchors.conf`, as Nixpkgs does.
##   * `dbus` (default on, Nixpkgs' `dbusSupport`): the D-Bus control
##     interface; the bus policy that lets the daemon own
##     `uk.org.thekelleys.dnsmasq` is installed under
##     `/usr/share/dbus-1/system.d`.
##
## IDN (`HAVE_LIBIDN2`), conntrack marking (`HAVE_CONNTRACK`) and nftables
## sets (`HAVE_NFTSET`) are left off: their libraries (libidn2,
## libnetfilter_conntrack, libnftables) are not in this catalog. Upstream's
## own default features (DHCP, DHCPv6, TFTP, scripts, authoritative DNS,
## ipset, loop detection and dump files) stay on. Nixpkgs' `postPatch` that
## adds `linux/sockios.h` to `dhcp.c` is not needed: 2.93's `dnsmasq.h`
## already includes it. The `contrib/lease-tools` helpers Nixpkgs also
## installs are not built.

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
  DnsmasqDnssecConfigKey* = "package.dnsmasqSource.dnssec"
    ## The key of the ``dnssec`` configurable.
  DnsmasqDbusConfigKey* = "package.dnsmasqSource.dbus"
    ## The key of the ``dbus`` configurable.
  DnsmasqBaseMakeVars* = [
    "PREFIX=/usr",
  ]
  DnsmasqNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "coreutils",
  ]
  DnsmasqBuildDeps* = [
    "nettle >=3.4",
    "gmp >=6.2",
    "dbus >=1.8",
    "linux-headers >=4.19",
  ]
  DnsmasqRuntimeDeps* = [
    "nettle >=3.4",
    "gmp >=6.2",
    "dbus >=1.8",
  ]

func dnsmasqCopts*(dnssec: bool = true; dbus: bool = true): seq[string] =
  ## The `HAVE_*` macros for one setting of the two configurables.
  if dnssec:
    result.add("-DHAVE_DNSSEC")
  if dbus:
    result.add("-DHAVE_DBUS")

func dnsmasqMakeVars*(dnssec: bool = true; dbus: bool = true): seq[string] =
  ## The make variables, passed to both the build and the install.
  ## ``COPTS`` is one argument: make receives it as a single assignment.
  result = @DnsmasqBaseMakeVars
  let copts = dnsmasqCopts(dnssec, dbus)
  if copts.len > 0:
    result.add("COPTS=" & copts.join(" "))

func dnsmasqDataFiles*(dnssec: bool = true;
                       dbus: bool = true): seq[(string, string)] =
  ## The data files the enabled features read: (source-tree path, install
  ## path under the prefix).
  if dnssec:
    result.add(("trust-anchors.conf", "share/dnsmasq/trust-anchors.conf"))
  if dbus:
    result.add(("dbus/dnsmasq.conf", "share/dbus-1/system.d/dnsmasq.conf"))

func dnsmasqInstallTargetCommand*(dnssec: bool = true;
                                  dbus: bool = true): string =
  ## Append a ``repro_install`` target to the upstream Makefile: upstream's
  ## ``install`` (daemon and manual) followed by the data files. It runs in
  ## the build tree, where the files are, under the same ``DESTDIR`` and
  ## ``PREFIX`` as ``install``. Written with ``printf`` so the recipe lines
  ## get their tab.
  var body = "\\n.PHONY: repro_install\\nrepro_install: install\\n"
  for (source, target) in dnsmasqDataFiles(dnssec, dbus):
    body.add("\\t$(INSTALL) -Dm644 " & source & " $(DESTDIR)$(PREFIX)/" &
      target & "\\n")
  "printf '" & body & "' >> ./src/Makefile"

proc dnssecRequested*(): bool =
  ## The ``dnssec`` configurable, ``true`` unless overridden.
  readConfigurable[bool](DnsmasqDnssecConfigKey)

proc dbusRequested*(): bool =
  ## The ``dbus`` configurable, ``true`` unless overridden.
  readConfigurable[bool](DnsmasqDbusConfigKey)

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
    ## The Makefile asks pkg-config for nettle's and dbus-1's flags.
    "pkg-config"
    ## The Makefile's `bld/pkg-wrapper` filters `COPTS` with sed.
    "sed"
    ## `install` places the daemon, its manual and the data files.
    "coreutils"

  buildDeps:
    ## DNSSEC: `pkg-config nettle hogweed`, and `-lgmp`.
    "nettle >=3.4"
    "gmp >=6.2"
    ## The D-Bus control interface: `pkg-config dbus-1`.
    "dbus >=1.8"
    "linux-headers >=4.19"

  config:
    ## DNSSEC validation (`-DHAVE_DNSSEC`), on as in Nixpkgs.
    dnssec: bool = true
    ## The D-Bus control interface (`-DHAVE_DBUS`), Nixpkgs' ``dbusSupport``.
    dbus: bool = true

  executable dnsmasq:
    ## `/usr/sbin/dnsmasq`.
    discard

  build:
    setCurrentOwningPackageOverride("dnsmasqSource")
    try:
      let dnssec = dnssecRequested()
      let dbus = dbusRequested()
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = dnsmasqMakeVars(dnssec, dbus),
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[dnsmasqInstallTargetCommand(dnssec, dbus)])
      discard pkg.executable("dnsmasq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "nettle >=3.4"
    "gmp >=6.2"
    "dbus >=1.8"
