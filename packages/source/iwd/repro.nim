## iwd, the iNet wireless daemon, from its kernel.org release tarball.
##
## iwd is a Wi-Fi daemon built on ell and the kernel's nl80211 and crypto
## interfaces; it does the WPA2/WPA3 and 802.1X work that wpa_supplicant
## does elsewhere and is driven over D-Bus by `iwctl`, NetworkManager or a
## desktop applet. This recipe builds the daemon, `iwctl`, the `iwmon`
## monitor and the wired 802.1X daemon `ead`, against the external ell
## recipe in this catalog.
##
## Digest: the SHA-256 is the one in kernel.org's signed `sha256sums.asc` for
## `pub/linux/network/wireless/` (the signature checks against the kernel.org
## checksum autosigner key). The bytes downloaded for this recipe match it.
##
## Build status: not built. The recipe is checked by its contract tests with
## a bare `nim` only; the first build runs at landing.
##
## Service files are installed the way the NetworkManager recipe installs
## them, under the package's own `/usr`: the units in
## `/usr/lib/systemd/system`, the D-Bus policy in
## `/usr/share/dbus-1/system.d`, the bus activation files in
## `/usr/share/dbus-1/system-services`, `80-iwd.link` in
## `/usr/lib/systemd/network` and `pkcs8.conf` in `/usr/lib/modules-load.d`.
## The directories are passed explicitly, so configure does not read them
## from the systemd and D-Bus pkg-config files.
##
## Patches: `patches/` holds the four fixes for memory-safety bugs in 3.12
## that Nixpkgs applies (`pkgs/by-name/iw/iwd/package.nix`), byte for byte
## as published at
## https://github.com/abhinavagarwal07/iwd-security-poc/tree/1d646278412ef446f30cb58025590e6ff5945cb0/patches
## They change only `src/rrm.c`, `src/ie.c` and `src/ft.c`. They close
## CVE-2026-115696 (the stack buffer overflow in the RRM beacon report,
## patch 0001), CVE-2026-115697 (the HE Capabilities off-by-one, 0002) and
## CVE-2026-115698 (the FTE sub-element underflow, 0004); 0003 fixes the
## `mde_equal()` self-comparison. Upstream has released no fix: there is no
## iwd commit after the 3.12 tag, and the patches come from the reporter,
## not from an upstream review. When iwd is bumped, drop each patch the new
## release already contains. `.gitattributes` keeps the patches byte-exact
## (they have whitespace-only context lines). `git apply` is
## run with repository discovery stopped at the recipe root, and a patch
## that is already applied is skipped, so a repeated configure step finds
## the same tree. Nixpkgs' `no_netdev_group.diff` is not applied: it removes
## the D-Bus policy stanza for the `netdev` group because NixOS has no such
## group, which is a distribution choice rather than a fix.
##
## Prior art: Nixpkgs builds from git with autoreconf and docutils, and
## passes `--enable-external-ell --enable-wired` with the same service
## directories. The release tarball ships a generated `configure` and the
## prebuilt manual pages, so neither autoreconf nor rst2man is needed here.
## Spack has no iwd package.
##
## Configurables: none. Nixpkgs exposes no override arguments for iwd.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IwdVersion* = "3.12"
  IwdSourceUrl* =
    "https://www.kernel.org/pub/linux/network/wireless/iwd-" & IwdVersion &
      ".tar.xz"
  IwdSourceHash* =
    "d89a5e45c7180170e19be828f9e944a768c593758094fc57a358d0e7c4cb1a49"
  IwdSourceRepository* =
    "https://git.kernel.org/pub/scm/network/wireless/iwd.git"
  IwdPatches* = [
    "patches/0001-rrm-fix-stack-buffer-overflow-in-rrm_report_beacon_r.patch",
    "patches/0002-ie-fix-off-by-one-in-HE-Capabilities-Channel-Width-S.patch",
    "patches/0003-ft-fix-mde_equal-self-comparison-and-type-mismatch.patch",
    "patches/0004-ie-fix-uint8_t-underflow-in-FTE-sub-element-parser.patch",
  ]
  IwdConfigureOptions* = [
    "--enable-external-ell",
    "--enable-wired",
    "--localstatedir=/var",
    "--with-dbus-datadir=/usr/share",
    "--with-dbus-busdir=/usr/share/dbus-1/system-services",
    "--with-systemd-unitdir=/usr/lib/systemd/system",
    "--with-systemd-networkdir=/usr/lib/systemd/network",
    "--with-systemd-modloaddir=/usr/lib/modules-load.d",
  ]
  IwdNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
    "git",
  ]
  IwdBuildDeps* = [
    "ell >=0.77",
    "readline >=6.0",
  ]

proc iwdPatchCommand*(): string =
  ## Applies `IwdPatches` to the fetched tree, skipping any patch that is
  ## already applied.
  var patches: seq[string]
  for patch in IwdPatches:
    patches.add("../" & patch)
  "( cd ./src && " &
    "export GIT_CEILING_DIRECTORIES=\"$(cd .. && pwd)\" " &
    "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null && " &
    "for p in " & patches.join(" ") & "; do " &
    "git apply -p1 --reverse --check \"$p\" 2>/dev/null || " &
    "git apply -p1 --whitespace=nowarn \"$p\"; done )"

package iwdSource:
  versions:
    "3.12":
      sourceRevision = IwdVersion
      sourceUrl = IwdSourceUrl
      sourceRepository = IwdSourceRepository

  fetch:
    url: IwdSourceUrl
    sha256: IwdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The release `configure` and `config.status` run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## ell and readline are found through pkg-config.
    "pkg-config"
    ## `git apply` applies the vendored fixes.
    "git"

  buildDeps:
    ## 3.12 refuses an external ell older than 0.77.
    "ell >=0.77"
    ## `iwctl` links readline.
    "readline >=6.0"

  config:
    discard

  executable iwdDaemon:
    ## `/usr/libexec/iwd`, started by `iwd.service` or by D-Bus activation of
    ## `net.connman.iwd`.
    discard

  executable iwctl:
    ## `/usr/bin/iwctl`, the interactive and scriptable client.
    discard

  build:
    setCurrentOwningPackageOverride("iwdSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @IwdConfigureOptions,
        srcPatches = @[iwdPatchCommand()])
      discard pkg.executableAlias("iwdDaemon", sourceName = "iwd")
      discard pkg.executable("iwctl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ell >=0.77"
    "readline >=6.0"
