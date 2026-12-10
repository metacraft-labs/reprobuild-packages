## Suil, the LV2 plugin UI embedding library, from the upstream release.
##
## Suil lets a host show a plugin's user interface when the plugin UI and the
## host use different toolkits, for example an X11 plugin UI inside a GTK 3
## or Qt 6 host window. The core `libsuil-0` loads one module per
## toolkit pair from `lib/suil-0/` at run time, so the library itself does
## not link any toolkit.
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL. jalv
## 1.10.0's `subprojects/suil.wrap` records the same hash.
##
## Build status: not built.
##
## Configurables, after nixpkgs' (`pkgs/by-name/su/suil`: `withGtk3`,
## `withQt5`, `withX11`) with the same defaults where they carry over:
##
## - `gtk3` (default on): the `suil_x11_in_gtk3` module. Upstream builds it
##   only when X11 and GTK 3's X11 backend (`gtk+-x11-3.0`) are both found.
## - `qt6` (default on): the `suil_x11_in_qt6` module. nixpkgs has no Qt 6
##   argument and builds the Qt 5 wrapper; this catalog has Qt 6 and no
##   Qt 5, so Qt 6 takes the place of nixpkgs' `withQt5`.
## - `x11` (default on): the `suil_x11` module and the X11 side of the GTK
##   wrapper.
##
## Always off: the GTK 2 and Qt 5 wrappers (no GTK 2 or Qt 5 in this
## catalog; nixpkgs also passes `gtk2=false`), Cocoa (macOS only), the docs
## (doxygen, Sphinx and a sphinxygen subproject download) and the tests.
## Upstream probes GTK 2 even with `gtk2=disabled` and uses it if present;
## the recipe declares no GTK 2 dependency, so a hermetic build cannot find
## it. Spack has no suil package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SuilVersion* = "0.10.26"
  SuilSourceUrl* =
    "https://download.drobilla.net/suil-" & SuilVersion & ".tar.xz"
  SuilSourceHash* =
    "62808916602c47d201a1ec2d246323a8048243f2bf972f859f0db1db4662ee43"
  SuilSourceRepository* = "https://gitlab.com/lv2/suil"
  SuilConfigureOptions* = [
    "gtk2=disabled",
    "qt5=disabled",
    "cocoa=disabled",
    "docs=disabled",
    "tests=disabled",
  ]
  SuilGtk3ConfigKey* = "package.suilSource.gtk3"
  SuilQt6ConfigKey* = "package.suilSource.qt6"
  SuilX11ConfigKey* = "package.suilSource.x11"
  SuilNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  SuilBuildDeps* = [
    "lv2 >=1.18.4",
    "libx11",
    "gtk3 >=3.14",
    "qt6-base >=6.2",
    "libxkbcommon >=1.5",
    "mesa >=23.3",
  ]
  SuilRuntimeDeps* = [
    "lv2 >=1.18.4",
    "libx11",
    "gtk3 >=3.14",
    "qt6-base >=6.2",
  ]

func suilFeature(on: bool): string =
  if on: "enabled" else: "disabled"

func suilMesonOptions*(gtk3, qt6, x11: bool): seq[string] =
  ## The Meson options for one choice of the configurables. Rendered rather
  ## than written out so the build and the tests cannot disagree.
  result = @SuilConfigureOptions
  result.add("gtk3=" & suilFeature(gtk3))
  result.add("qt6=" & suilFeature(qt6))
  result.add("x11=" & suilFeature(x11))

proc suilRequestedMesonOptions*(): seq[string] =
  ## The Meson options for the configurables as currently set.
  suilMesonOptions(
    readConfigurable[bool](SuilGtk3ConfigKey),
    readConfigurable[bool](SuilQt6ConfigKey),
    readConfigurable[bool](SuilX11ConfigKey))

package suilSource:
  versions:
    "0.10.26":
      sourceRevision = "v" & SuilVersion
      sourceUrl = SuilSourceUrl
      sourceRepository = SuilSourceRepository

  fetch:
    url: SuilSourceUrl
    sha256: SuilSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    ## The project declares C and C++; the Qt wrapper is C++17.
    "gcc >=11"
    ## lv2, x11, gtk+-3.0, gtk+-x11-3.0 and Qt6Widgets are found through
    ## pkg-config.
    "pkg-config"

  buildDeps:
    "lv2 >=1.18.4"
    ## Xlib, for `suil_x11` and both wrappers (the Qt 6 one includes
    ## `X11/Xlib.h` without declaring the dependency).
    "libx11"
    ## GTK 3 with its X11 backend, for `suil_x11_in_gtk3`.
    "gtk3 >=3.14"
    ## Qt6Widgets, for `suil_x11_in_qt6`.
    "qt6-base >=6.2"
    ## Qt6Gui's pkg-config file requires xkbcommon and OpenGL, so a Qt 6
    ## consumer builds against both. The engine adds these two to any
    ## package that builds against qt6-base; they are named here so the
    ## recipe states its whole build closure.
    "libxkbcommon >=1.5"
    "mesa >=23.3"

  config:
    ## Build the X11-in-GTK 3 wrapper module.
    gtk3: bool = true
    ## Build the X11-in-Qt 6 wrapper module.
    qt6: bool = true
    ## Build the X11 host module and the X11 side of the GTK wrapper.
    x11: bool = true

  library libSuil:
    ## `libsuil-0.so.0`, `include/suil-0/suil/suil.h`, `suil-0.pc` and the
    ## wrapper modules under `lib/suil-0/`.
    discard

  build:
    setCurrentOwningPackageOverride("suilSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = suilRequestedMesonOptions(),
        wrapMode = "nofallback")
      discard pkg.library("libSuil")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "lv2 >=1.18.4"
    "libx11"
    "gtk3 >=3.14"
    "qt6-base >=6.2"
