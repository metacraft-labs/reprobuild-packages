## iptables built from its upstream release tarball.
##
## iptables is the netfilter project's packet-filter administration tool. One
## build installs two front ends: `xtables-legacy-multi`, which drives the
## old `ip_tables`/`ip6_tables` kernel interface, and `xtables-nft-multi`,
## which speaks the same command language to nf_tables through libnftnl and
## libmnl. Container networking (LXC's `lxc-net`, Android's netd inside a
## container) programs NAT and filtering through it.
##
## The fetch pins the release tarball from netfilter.org by its SHA-256,
## which agrees with the `.sha256sum` file netfilter.org publishes beside it
## and with the hash Nixpkgs records for 1.8.13; the tarball's detached
## signature verifies against the Netfilter Core Team key that signed it.
## Spack does not package iptables.
##
## ## Configuration
##
## The configure flags follow Nixpkgs' `iptables` (`--enable-devel`,
## `--enable-libipq`, shared libraries only) with three deviations, each
## because the library it needs is not in this catalog:
##
##   * `--disable-bpf-compiler` and `--disable-nfsynproxy`: Nixpkgs enables
##     both; each links libpcap.
##   * `--disable-libnfnetlink`: upstream's default is to use libnfnetlink
##     when pkg-config finds it, so the result would depend on the host.
##     It only adds the `nfnl_osf` fingerprint loader.
##   * `--disable-connlabel`: likewise probed by default; the `connlabel`
##     match needs libnetfilter_conntrack.
##
## Nixpkgs' one override argument, `nftablesCompat ? true`, is mirrored as
## the `nftablesCompat` configurable, with the same default:
##
##   * on: the nftables backend is built, and the plain names (`iptables`,
##     `ip6tables` and their `-save`/`-restore`) point at
##     `xtables-nft-multi`, as Nixpkgs' `postInstall` makes them. The
##     `-legacy` names still reach the legacy backend.
##   * off: `--disable-nftables`; only the legacy backend is built, the plain
##     names stay on `xtables-legacy-multi`, and libmnl and libnftnl are not
##     linked. They stay declared as dependencies, and `xtablesNftMulti`
##     stays declared as an executable (it is only staged with the option
##     on): a configuration value cannot remove a declared dependency or
##     artifact here.
##
## `iptables-apply` (and its `ip6tables-apply` link) is a bash script
## (`#!/bin/bash`); `bash` is not declared at run time, so a system that
## uses it provides it.
##
## Nixpkgs also applies a patch for building against Linux 7.3 UAPI headers;
## the catalog's `linux-headers` is the 6.6 series, which does not need it.
## The tarball ships its generated `configure`, and no grammar sources, so
## neither autoreconf nor bison/flex is needed.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IptablesVersion* = "1.8.13"
  IptablesSourceUrl* =
    "https://www.netfilter.org/projects/iptables/files/iptables-" &
      IptablesVersion & ".tar.xz"
  IptablesSourceHash* =
    "1afcd33da9e8f913ace6a2126788162e207e26f5d5e29c6573c0e581ffc58b99"
  IptablesSourceRepository* = "https://git.netfilter.org/iptables"
  IptablesBaseConfigureOptions* = [
    "--disable-static",
    "--enable-devel",
    "--enable-libipq",
    "--disable-bpf-compiler",
    "--disable-nfsynproxy",
    "--disable-libnfnetlink",
    "--disable-connlabel",
  ]
  IptablesNftablesCompatConfigKey* = "package.iptablesSource.nftablesCompat"
    ## The key of the ``nftablesCompat`` configurable the ``config:`` block
    ## below declares.
  IptablesPlainNames* = [
    "iptables",
    "iptables-restore",
    "iptables-save",
    "ip6tables",
    "ip6tables-restore",
    "ip6tables-save",
  ]
    ## The unsuffixed commands, which upstream's install links to
    ## `xtables-legacy-multi`.
  IptablesNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
    "grep",
    "pkg-config",
    "ln",
  ]
  IptablesBuildDeps* = [
    "libmnl >=1.0",
    "libnftnl >=1.2.6",
    "linux-headers >=4.19",
  ]
  IptablesRuntimeDeps* = [
    "libmnl >=1.0",
    "libnftnl >=1.2.6",
  ]

func iptablesConfigureOptions*(nftablesCompat: bool = true): seq[string] =
  ## The configure flags for one setting of ``nftablesCompat``. With it on
  ## nothing is added: the nftables backend is upstream's default.
  result = @IptablesBaseConfigureOptions
  if not nftablesCompat:
    result.add("--disable-nftables")

func iptablesNftLinksCommand*(): string =
  ## Re-point the plain command names at the nftables backend in the staged
  ## install. The links are relative, like the ones upstream installs.
  "cd \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/sbin\" && for n in " &
    IptablesPlainNames.join(" ") &
    "; do ln -sf xtables-nft-multi \"$n\"; done"

func iptablesPostInstallCommands*(nftablesCompat: bool = true): seq[string] =
  if nftablesCompat:
    result.add(iptablesNftLinksCommand())

proc nftablesCompatRequested*(): bool =
  ## The ``nftablesCompat`` configurable, ``true`` unless overridden. Read
  ## through the key-only reader, so a misspelt key fails instead of
  ## quietly answering with a default.
  readConfigurable[bool](IptablesNftablesCompatConfigKey)

package iptablesSource:
  versions:
    "1.8.13":
      sourceRevision = "v" & IptablesVersion
      sourceUrl = IptablesSourceUrl
      sourceRepository = IptablesSourceRepository

  fetch:
    url: IptablesSourceUrl
    sha256: IptablesSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## configure and libtool edit and search text with these.
    "sed"
    "grep"
    ## configure finds libmnl and libnftnl through pkg-config.
    "pkg-config"
    ## `make install` links every command name to its multi-call binary.
    "ln"

  buildDeps:
    ## The nftables backend: `configure.ac` requires `libmnl >= 1.0` and
    ## `libnftnl >= 1.2.6`.
    "libmnl >=1.0"
    "libnftnl >=1.2.6"
    "linux-headers >=4.19"

  config:
    ## Build the nftables backend and point the plain command names at it,
    ## as Nixpkgs' ``nftablesCompat`` does. Off builds the legacy backend
    ## only.
    nftablesCompat: bool = true

  executable xtablesNftMulti:
    ## `xtables-nft-multi`, behind `iptables-nft`, `ip6tables-nft`,
    ## `arptables-nft`, `ebtables-nft`, the `*-translate` tools and the
    ## plain `iptables`/`ip6tables` names. Built only with
    ## ``nftablesCompat``.
    discard

  executable xtablesLegacyMulti:
    ## `xtables-legacy-multi`, behind `iptables-legacy` and
    ## `ip6tables-legacy`.
    discard

  library libXtables:
    ## `libxtables.so.12`, the extension loader both front ends share, with
    ## `xtables.h` and `xtables.pc` (`--enable-devel`) and the
    ## `xtables/libxt_*.so` extensions.
    discard

  library libIpq:
    ## `libipq.so.0`, the legacy userspace packet-queue library
    ## (`--enable-libipq`).
    discard

  build:
    setCurrentOwningPackageOverride("iptablesSource")
    try:
      let nftablesCompat = nftablesCompatRequested()
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = iptablesConfigureOptions(nftablesCompat),
        postInstallCommands = iptablesPostInstallCommands(nftablesCompat))
      if nftablesCompat:
        discard pkg.executable("xtablesNftMulti")
      discard pkg.executable("xtablesLegacyMulti")
      discard pkg.library("libXtables")
      discard pkg.library("libIpq")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libmnl >=1.0"
    "libnftnl >=1.2.6"
