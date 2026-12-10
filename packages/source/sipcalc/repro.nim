## sipcalc, built from the upstream release tarball.
##
## sipcalc is an IPv4 and IPv6 subnet calculator. Given an address and a
## prefix (or a netmask, or a range) it prints the network, broadcast and
## usable host range, splits networks into subnets, and reads the addresses
## of local network interfaces by name.
##
## Source: the 1.1.6 release tarball on routemeister.net, the latest release
## (2013-01-14). Upstream publishes no checksum or signature, so the SHA-256
## below was computed over the bytes downloaded from that URL. It equals the
## hash nixpkgs pins and the `Checksums-Sha256` of Debian's
## `sipcalc_1.1.6-3.dsc`, whose orig tarball is the same file.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64.
##
## sipcalc links only libc. The tarball ships a generated `configure`, so no
## Autotools run. `make install` puts `sipcalc` in `bin`, with its
## `sipcalc.1` page. nixpkgs (`pkgs/by-name/si/sipcalc`) uses no patches,
## flags or options, and Debian carries no patches either; Spack has no
## sipcalc package. There is no configuration to offer.
##
## One deviation, for a hermetic build: upstream's `configure` adds
## `-I/usr/local/include` and `-L/usr/local/lib` whenever those directories
## exist on the build machine (Debian's build logs show it). The recipe turns
## those two probes off, so nothing from the host's `/usr/local` reaches the
## compile or the link.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SipcalcVersion* = "1.1.6"
  SipcalcSourceUrl* =
    "https://www.routemeister.net/projects/sipcalc/files/sipcalc-" &
      SipcalcVersion & ".tar.gz"
  SipcalcSourceHash* =
    "cfd476c667f7a119e49eb5fe8adcfb9d2339bc2e0d4d01a1d64b7c229be56357"
  SipcalcSourceRepository* = "https://github.com/sii/sipcalc"
  SipcalcConfigureOptions* = [
    "--disable-dependency-tracking",
  ]
  ## Replaces `configure`'s two host probes with `if false;`, then fails
  ## the build if either is still there. Each expression matches exactly
  ## one line of the 1.1.6 script.
  SipcalcSourcePatches* = [
    "sed -i -e 's|^if test -d /usr/local/include;$|if false;|' " &
      "-e 's|^if test -d /usr/local/lib;$|if false;|' src/configure",
    "if grep -q '^if test -d /usr/local/' src/configure; then " &
      "echo 'sipcalc: a /usr/local probe is left in configure' >&2; " &
      "exit 1; fi",
  ]
  SipcalcNativeBuildDeps* = [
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

package sipcalcSource:
  versions:
    "1.1.6":
      sourceRevision = SipcalcVersion
      sourceUrl = SipcalcSourceUrl
      sourceRepository = SipcalcSourceRepository

  fetch:
    url: SipcalcSourceUrl
    sha256: SipcalcSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make"
    ## The source patch, configure and config.status.
    "sed"
    "grep"
    "awk"
    "cmp"
    "diff"
    "find"
    ## `make install` and the shipped `install-sh` fallback.
    "cp"
    "mkdir"
    "rm"
    "mv"
    "chmod"

  buildDeps:
    ## libc only.
    discard

  config:
    discard

  executable sipcalc:
    ## The subnet calculator.
    discard

  build:
    setCurrentOwningPackageOverride("sipcalcSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @SipcalcConfigureOptions,
        srcPatches = @SipcalcSourcePatches)
      discard pkg.executable("sipcalc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
