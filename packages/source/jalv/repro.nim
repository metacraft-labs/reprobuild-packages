## Jalv, the minimal LV2 host, from the upstream release.
##
## Jalv runs a single LV2 plugin as an audio client, with its UI when one is
## available. It is the reference host for trying and debugging plugins:
## `jalv` is the console front end and `jalv.gtk3` the GTK 3 one. On
## ReproOS the audio backend is the JACK API, which PipeWire provides.
##
## Source: the release tarball on download.drobilla.net. Upstream publishes
## only a detached OpenPGP signature beside it, no checksum file, so the
## SHA-256 below was computed over the bytes downloaded from that URL.
## nixpkgs is at 1.6.8 and fetches the git tag, so it has no hash to
## compare.
##
## Build status: not built.
##
## The version matrix is jalv's own `meson.build` minimum: zix 0.8.0,
## serd 0.32.2, sord 0.16.16, lv2 1.18.0, sratom 0.6.4, lilv 0.28.0 and
## suil 0.10.0. Upstream ships Meson wraps for all of them, and `lv2.wrap`
## follows a git branch; the build uses `wrap_mode=nofallback`, so only
## the catalog's packages are used.
##
## Configurables, after nixpkgs' (`pkgs/by-name/ja/jalv`: `useJack`,
## `useQt`) with the same defaults:
##
## - `jack` (default on): the JACK backend, `jack=enabled portaudio=disabled`
##   (nixpkgs `useJack`). Off selects PortAudio, which this catalog does
##   not package yet.
## - `gtk3` (default on): `jalv.gtk3`, its desktop entry and metainfo.
## - `qt6` (default off): `jalv.qt6`. nixpkgs' `useQt` builds the Qt 5
##   front end instead of GTK; this catalog has Qt 6 and no Qt 5. It needs
##   `qt6-base`, which the recipe does not declare while the option is off.
## - `suil` (default on): plugin UIs embedded through suil.
##
## Always off: the Qt 5 front end, the tests and the HTML man pages. The
## man pages for the built front ends are installed. Spack has no jalv
## package.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  JalvVersion* = "1.10.0"
  JalvSourceUrl* =
    "https://download.drobilla.net/jalv-" & JalvVersion & ".tar.xz"
  JalvSourceHash* =
    "5b49a4344c4d5608d2e30e4db5332c857ca61fd6333fb6f32c8a6c469b6d37ad"
  JalvSourceRepository* = "https://gitlab.com/drobilla/jalv"
  JalvConfigureOptions* = [
    "qt5=disabled",
    "man_html=disabled",
    "tests=disabled",
  ]
  JalvJackConfigKey* = "package.jalvSource.jack"
  JalvGtk3ConfigKey* = "package.jalvSource.gtk3"
  JalvQt6ConfigKey* = "package.jalvSource.qt6"
  JalvSuilConfigKey* = "package.jalvSource.suil"
  JalvNativeBuildDeps* = [
    "meson >=0.56",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  JalvBuildDeps* = [
    "zix >=0.8.0",
    "serd >=0.32.2",
    "sord >=0.16.16",
    "lv2 >=1.18.0",
    "sratom >=0.6.4",
    "lilv >=0.28.0",
    "suil >=0.10.0",
    "gtk3 >=3.12",
    "pipewire >=1.0",
  ]

func jalvFeature(on: bool): string =
  if on: "enabled" else: "disabled"

func jalvMesonOptions*(jack, gtk3, qt6, suil: bool): seq[string] =
  ## The Meson options for one choice of the configurables. Rendered rather
  ## than written out so the build and the tests cannot disagree.
  result = @JalvConfigureOptions
  result.add("jack=" & jalvFeature(jack))
  result.add("portaudio=" & jalvFeature(not jack))
  result.add("gtk3=" & jalvFeature(gtk3))
  result.add("qt6=" & jalvFeature(qt6))
  result.add("suil=" & jalvFeature(suil))

proc jalvRequestedMesonOptions*(): seq[string] =
  ## The Meson options for the configurables as currently set.
  jalvMesonOptions(
    readConfigurable[bool](JalvJackConfigKey),
    readConfigurable[bool](JalvGtk3ConfigKey),
    readConfigurable[bool](JalvQt6ConfigKey),
    readConfigurable[bool](JalvSuilConfigKey))

package jalvSource:
  versions:
    "1.10.0":
      sourceRevision = "v" & JalvVersion
      sourceUrl = JalvSourceUrl
      sourceRepository = JalvSourceRepository

  fetch:
    url: JalvSourceUrl
    sha256: JalvSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.56"
    "ninja >=1.10"
    ## The project declares C and C++.
    "gcc >=11"
    ## Every library dependency, and `jack.pc`, is found through pkg-config.
    "pkg-config"

  buildDeps:
    "zix >=0.8.0"
    "serd >=0.32.2"
    "sord >=0.16.16"
    "lv2 >=1.18.0"
    "sratom >=0.6.4"
    "lilv >=0.28.0"
    "suil >=0.10.0"
    ## gtk+-3.0 and gdk-3.0, for `jalv.gtk3`.
    "gtk3 >=3.12"
    ## The JACK API (`jack.pc`, `libjack.so`) from PipeWire's JACK
    ## implementation.
    "pipewire >=1.0"

  config:
    ## Use the JACK backend; off selects PortAudio.
    jack: bool = true
    ## Build the GTK 3 front end `jalv.gtk3`.
    gtk3: bool = true
    ## Build the Qt 6 front end `jalv.qt6`.
    qt6: bool = false
    ## Embed plugin UIs through suil.
    suil: bool = true

  executable jalv:
    ## The console host.
    discard

  executable jalvGtk3:
    ## `jalv.gtk3`, the GTK 3 host.
    discard

  build:
    setCurrentOwningPackageOverride("jalvSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = jalvRequestedMesonOptions(),
        wrapMode = "nofallback")
      discard pkg.executable("jalv")
      discard pkg.executable("jalvGtk3")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zix >=0.8.0"
    "serd >=0.32.2"
    "sord >=0.16.16"
    "lv2 >=1.18.0"
    "sratom >=0.6.4"
    "lilv >=0.28.0"
    "suil >=0.10.0"
    "gtk3 >=3.12"
    "pipewire >=1.0"
