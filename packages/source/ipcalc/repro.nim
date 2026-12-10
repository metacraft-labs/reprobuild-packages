## ipcalc: an IPv4 and IPv6 address calculator, from the upstream release.
##
## `ipcalc` prints the network, netmask, broadcast address, host range and
## address space of an address and prefix, splits and aggregates networks,
## and with `-m`, `-n`, `-b`, ... prints shell assignments for scripts. This
## is the C program from gitlab.com/ipcalc/ipcalc (Fedora's `ipcalc`,
## Debian's `ipcalc-ng`), not the Perl script Debian ships as `ipcalc`.
##
## Source: the release tarball upstream uploads to the generic package
## registry of gitlab.com/ipcalc/ipcalc. The SHA-256 below is the one the
## registry publishes for that file, and the bytes downloaded from the URL
## match it; the SHA-512 in Fedora's `sources` for the same tarball matches
## those bytes too. Upstream also signs the tarball.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with Meson from its release-tarball realization.
##
## Geo-information (`-g` and the country lines of `-i`) needs libmaxminddb,
## which the catalog does not have, so the recipe turns it off:
## `use_maxminddb=disabled`, and `use_runtime_linking=disabled` so no
## run-time loader for it is compiled in either. nixpkgs
## (`pkgs/by-name/ip/ipcalc`, 1.2.0) links libmaxminddb directly, with the
## same `use_runtime_linking=disabled`, and builds the man page with
## `ronn`, which the catalog does not have either, so no `ipcalc.1` is
## installed here. nixpkgs' only override argument, `withGeo`, is a
## leftover that rejects every value, and Spack's `ipcalc` is a 0.2.x
## Makefile recipe that does not apply to 1.2, so there is no option to
## mirror. Upstream publishes no Linux binaries.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IpcalcVersion* = "1.2.1"
  IpcalcSourceUrl* =
    "https://gitlab.com/api/v4/projects/ipcalc%2Fipcalc/packages/generic/" &
      "ipcalc/" & IpcalcVersion & "/ipcalc-" & IpcalcVersion & ".tar.xz"
  IpcalcSourceHash* =
    "66f028b0735091326ec109f2310997125f76c689aa682e0c6a0fcdeffbe5bd9d"
  IpcalcSourceRepository* = "https://gitlab.com/ipcalc/ipcalc"
  IpcalcConfigureOptions* = [
    "use_maxminddb=disabled",
    "use_runtime_linking=disabled",
  ]
  IpcalcNativeBuildDeps* = [
    "meson >=0.53",
    "ninja >=1.10",
    "gcc >=11",
    "python3",
  ]

package ipcalcSource:
  versions:
    "1.2.1":
      sourceRevision = IpcalcVersion
      sourceUrl = IpcalcSourceUrl
      sourceRepository = IpcalcSourceRepository

  fetch:
    url: IpcalcSourceUrl
    sha256: IpcalcSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.53"
    "ninja >=1.10"
    "gcc >=11"
    ## Meson runs on it.
    "python3"

  buildDeps:
    ## libc only, with geo-information off.
    discard

  config:
    discard

  executable ipcalc:
    ## The calculator; no man page without `ronn`.
    discard

  build:
    setCurrentOwningPackageOverride("ipcalcSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @IpcalcConfigureOptions)
      discard pkg.executable("ipcalc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
