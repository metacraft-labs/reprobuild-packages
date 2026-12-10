## fping, built from the upstream release tarball.
##
## fping sends ICMP echo requests to many hosts at once, round-robin, and
## reports which of them answer, with per-host round-trip statistics. Scripts
## use it to sweep a subnet; monitoring systems use it to probe many targets
## cheaply.
##
## Source: the release tarball on fping.org, byte-identical to the asset of
## the `v5.6` GitHub release. Upstream publishes only a detached OpenPGP
## signature beside it, no checksum file, so the SHA-256 below was computed
## over the bytes downloaded from that URL.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64.
##
## fping links only libc. The tarball ships a generated `configure`, so no
## Autotools run. `make install` puts `fping` in `sbin`, with its `fping.8`
## page. nixpkgs (`pkgs/by-name/fp/fping`) passes `--enable-ipv6
## --enable-ipv4` and nothing else, and does not run the unit tests; Spack's
## `fping` builds the GitHub tag archive with Autotools and has no variants.
##
## At run time fping needs either a raw ICMP socket (root, or the
## `cap_net_raw` capability) or an unprivileged ICMP datagram socket, which
## the kernel grants only to groups inside `net.ipv4.ping_group_range`. With
## neither it exits with "can't create socket (must run as root?)". The recipe
## grants no capability: that is the installing system's decision.
##
## Configurable, with nixpkgs' defaults:
##
## - `ipv4` and `ipv6` (both default on): `--enable-` or `--disable-` each
##   address family. Enabling IPv6 explicitly, as nixpkgs does, makes missing
##   IPv6 headers a configure error instead of a silent omission. Upstream
##   refuses to disable both, and so does the recipe.
## - `safeLimits` (default off, as upstream): `--enable-safe-limits` raises
##   the smallest `-i` interval to 1 ms and the smallest `-p` period to 10 ms.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FpingVersion* = "5.6"
  FpingSourceUrl* =
    "https://fping.org/dist/fping-" & FpingVersion & ".tar.gz"
  FpingSourceHash* =
    "fb5a15e1ad5ce8f287383d985ba18818c83d2460c7a5df4f65b2362300035d93"
  FpingSourceRepository* = "https://github.com/schweikert/fping"
  FpingConfigureOptions* = [
    "--disable-dependency-tracking",
  ]
  FpingIpv4ConfigKey* = "package.fpingSource.ipv4"
  FpingIpv6ConfigKey* = "package.fpingSource.ipv6"
  FpingSafeLimitsConfigKey* = "package.fpingSource.safeLimits"
  FpingNativeBuildDeps* = [
    "gcc >=11",
    "make",
    "sed",
    "grep",
    "awk",
    "cmp",
    "diff",
    "find",
    "cp",
    "mkdir",
    "rm",
    "mv",
    "chmod",
  ]

func fpingConfigureOptions*(ipv4, ipv6, safeLimits: bool): seq[string] =
  ## The configure options for one choice of the configurables. Upstream's
  ## configure refuses to build with neither address family, so this does
  ## too, before any action runs.
  if not ipv4 and not ipv6:
    raise newException(ValueError,
      "fping needs IPv4 or IPv6: `ipv4` and `ipv6` cannot both be off")
  result = @FpingConfigureOptions
  result.add(if ipv4: "--enable-ipv4" else: "--disable-ipv4")
  result.add(if ipv6: "--enable-ipv6" else: "--disable-ipv6")
  if safeLimits:
    result.add("--enable-safe-limits")

proc fpingRequestedConfigureOptions*(): seq[string] =
  ## The configure options for the configurables as currently set.
  fpingConfigureOptions(
    readConfigurable[bool](FpingIpv4ConfigKey),
    readConfigurable[bool](FpingIpv6ConfigKey),
    readConfigurable[bool](FpingSafeLimitsConfigKey))

package fpingSource:
  versions:
    "5.6":
      sourceRevision = "v" & FpingVersion
      sourceUrl = FpingSourceUrl
      sourceRepository = FpingSourceRepository

  fetch:
    url: FpingSourceUrl
    sha256: FpingSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make"
    ## configure and config.status.
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    "find"
    ## `make install` and the generated `install-sh` fallback.
    "cp"
    "mkdir"
    "rm"
    "mv"
    "chmod"

  buildDeps:
    ## libc only.
    discard

  config:
    ## Ping IPv4 hosts.
    ipv4: bool = true

    ## Ping IPv6 hosts.
    ipv6: bool = true

    ## Restrict `-i` to at least 1 ms and `-p` to at least 10 ms.
    safeLimits: bool = false

  executable fping:
    ## Pings many hosts in parallel; installed in `sbin`.
    discard

  build:
    setCurrentOwningPackageOverride("fpingSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = fpingRequestedConfigureOptions())
      discard pkg.executable("fping")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
