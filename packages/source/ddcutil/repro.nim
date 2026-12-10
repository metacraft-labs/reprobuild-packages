## ddcutil built from the upstream release tarball.
##
## ddcutil queries and changes monitor settings -- brightness, contrast,
## input source and the rest of the MCCS feature set -- over DDC/CI on the
## display's I2C bus (through the kernel's `i2c-dev` interface), or over USB
## for monitors that expose the same controls as a HID device. It installs
## the `ddcutil` command and `libddcutil`, the shared library graphical
## front ends link against.
##
## Source: the tarball upstream publishes on its project site. Upstream
## publishes no checksum file and no signature for it, so the SHA-256 below
## was computed over the bytes downloaded on 2026-12-10. It equals the hash
## Nixpkgs records for 3.0.2. Upstream's git tag `v3.0.2` is signed (Sanford
## Rockowitz, `0A0B7F02B734DB4909B4EF56F19063025292BC65`; the signature
## verified), and each of the 600 files the tarball shares with the tagged
## tree is byte-identical to it. The tarball adds the generated autotools
## files and a few build leftovers the build does not use.
##
## Build: the release tarball ships a generated `configure` (Autoconf
## 2.72), which this recipe runs, as the catalog does for such tarballs;
## Nixpkgs regenerates it with `autoreconfHook`. The dependencies are
## Nixpkgs': GLib, jansson, libacl, libudev, libdrm, libusb, libdbus and the
## X11 client libraries (Xlib, XRandR, Xext) that upstream's default
## `--enable-x11` needs, plus zlib, which `configure` requires for the
## shared library. (Nixpkgs also lists libgudev, which 3.0.2 no longer
## uses.) Two upstream defaults change:
## `--disable-build-timestamp` keeps `__DATE__` and `__TIME__` out of the
## binaries, as upstream's packaging notes advise for reproducible builds,
## and `--disable-systemd` drops the journal reader of the
## `environment` report, so the build does not depend on libudev coming from
## systemd (Nixpkgs gets libsystemd through its `udev`). The other features
## keep upstream's defaults, spelled out. Neither Nixpkgs (no flags) nor
## Spack (no package) has options to mirror.
##
## Not built: this recipe has passed its contract test only. In the cloud
## sandbox, `repro build` taking its tools from PATH stopped before
## building: that mode looks for each library below on PATH as well and
## does not fall back to the library's source recipe. A plain build of
## the same tarball with the options below, against Nixpkgs' libraries,
## configured, compiled and installed `ddcutil` and `libddcutil.so.5.6.2`
## on 2026-12-10, and `ddcutil --version` reported 3.0.2.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DdcutilVersion* = "3.0.2"
  DdcutilSourceUrl* =
    "https://www.ddcutil.com/tarballs/ddcutil-" & DdcutilVersion & ".tar.gz"
  DdcutilSourceHash* =
    "2ebcf0c75ee21e22fcc186d73dc38a2dc4cd7a296ac1fef66d740e795dac80d9"
  DdcutilSourceRepository* = "https://github.com/rockowitz/ddcutil"
  DdcutilConfigureOptions* = [
    "--enable-lib",
    "--enable-udev",
    "--enable-usb",
    "--enable-drm",
    "--enable-dbus",
    "--enable-x11",
    "--disable-systemd",
    "--disable-build-timestamp",
  ]
  DdcutilNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
    "linux-headers",
  ]
  DdcutilBuildDeps* = [
    "glib2 >=2.40",
    "jansson >=2.0",
    "libacl",
    "libudev",
    "libdrm >=2.4.67",
    "libusb >=1.0.15",
    "dbus",
    "libx11",
    "libxrandr",
    "libxext",
    "zlib",
  ]

package ddcutilSource:
  versions:
    "3.0.2":
      sourceRevision = "v" & DdcutilVersion
      sourceUrl = DdcutilSourceUrl
      sourceRepository = DdcutilSourceRepository

  fetch:
    url: DdcutilSourceUrl
    sha256: DdcutilSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Helpers the generated `configure` and `config.status` run.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## `configure` finds every library below through its `.pc` file.
    "pkg-config"
    ## `<linux/i2c-dev.h>` and `<linux/i2c.h>` for DDC/CI, `<linux/hiddev.h>`
    ## and `<linux/hidraw.h>` for USB monitors.
    "linux-headers"

  buildDeps:
    ## `PKG_CHECK_MODULES(GLIB, glib-2.0 >= 2.40)`.
    "glib2 >=2.40"
    ## Reads and writes the display cache (`~/.cache/ddcutil/displays`) as
    ## JSON.
    "jansson >=2.0"
    ## Checks whether ACLs give the user read-write access to a device node.
    "libacl"
    ## Display and I2C-bus discovery (`--enable-udev`, required).
    "libudev"
    ## DRM connector queries; upstream cannot build without them.
    "libdrm >=2.4.67"
    ## USB-connected monitors (`--enable-usb`).
    "libusb >=1.0.15"
    ## Suspend and resume notifications (`--enable-dbus`).
    "dbus"
    ## `--enable-x11`: display-change events through Xlib and RandR.
    "libx11"
    "libxrandr"
    "libxext"
    ## `--enable-lib` makes `configure` require zlib
    ## (`PKG_CHECK_MODULES(ZLIB, zlib)`) and puts it on the shared library's
    ## link line; no zlib symbol is used, so an as-needed link drops it.
    "zlib"

  config:
    discard

  executable ddcutil:
    discard

  library libddcutil:
    ## `libddcutil.so.5`, its headers and `ddcutil.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("ddcutilSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DdcutilConfigureOptions)
      discard pkg.executable("ddcutil")
      discard pkg.library("libddcutil")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
