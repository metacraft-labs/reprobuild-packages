## wayland-protocols built from its upstream 1.50 release.
##
## wayland-protocols is the collection of stable, staging and unstable
## Wayland protocol extensions (xdg-shell, linux-dmabuf, viewporter,
## presentation-time, ...). It ships no code: Meson installs the protocol
## XML under `share/wayland-protocols/{stable,staging,unstable}` and the
## data-only `share/pkgconfig/wayland-protocols.pc`, whose `pkgdatadir`
## variable is how wlroots, sway, mutter, gtk4, Qt and kwin find the XML
## they run `wayland-scanner` over. When `wayland-scanner` is available,
## the build also generates and installs the protocols' enum headers
## under `include/wayland-protocols`; the recipe always provides it (from
## the catalog's `wayland`), so the installed tree does not depend on
## what the build host happens to have.
##
## Source: the release tarball on gitlab.freedesktop.org. Its SHA-256 is
## the one upstream publishes beside it
## (`wayland-protocols-1.50.tar.xz.sha256sum`); the downloaded bytes
## matched it, and nixpkgs records the same digest.
##
## Prior art: nixpkgs `pkgs/by-name/wa/wayland-protocols/package.nix`
## (1.50; meson, ninja, wayland-scanner; `-Dtests=` follows `doCheck`) and
## Spack's `wayland_protocols/package.py` (meson; `-Dtests=` follows
## `run_tests`; it stops at 1.45). Both build without tests unless they
## run them. This recipe passes `tests=false`: the test programs need a
## C and C++ compiler, libwayland and Python, which a data-only package
## should not pull into its closure. `wrap_mode=nofallback` keeps Meson
## from building wayland as a subproject.
##
## Status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  WaylandProtocolsVersion* = "1.50"
  WaylandProtocolsSourceUrl* =
    "https://gitlab.freedesktop.org/wayland/wayland-protocols/-/releases/" &
      WaylandProtocolsVersion & "/downloads/wayland-protocols-" &
      WaylandProtocolsVersion & ".tar.xz"
  WaylandProtocolsSourceHash* =
    "4460c20cfcf68b994a5ee206ed15fc19ad312f16c96075186e83b0e3f4aa48a5"
  WaylandProtocolsSourceRepository* =
    "https://gitlab.freedesktop.org/wayland/wayland-protocols"
  WaylandProtocolsConfigureOptions* = [
    "tests=false",
  ]
  WaylandProtocolsNativeBuildDeps* = [
    "meson >=0.58",
    "ninja >=1.10",
    "pkg-config",
    "wayland >=1.23",
  ]

package waylandProtocolsSource:
  versions:
    "1.50":
      sourceRevision = WaylandProtocolsVersion
      sourceUrl = WaylandProtocolsSourceUrl
      sourceRepository = WaylandProtocolsSourceRepository

  fetch:
    url: WaylandProtocolsSourceUrl
    sha256: WaylandProtocolsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    ## Meson finds `wayland-scanner` through its pkg-config file.
    "pkg-config"
    ## Provides `wayland-scanner`, which generates the enum headers.
    "wayland >=1.23"

  config:
    discard

  files waylandProtocolsData:
    ## The protocol XML, the enum headers and `wayland-protocols.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("waylandProtocolsSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @WaylandProtocolsConfigureOptions,
        wrapMode = "nofallback")
      discard pkg.files("waylandProtocolsData")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
