## rofi, the window switcher, application launcher and dmenu replacement,
## from its upstream release tarball, built for Wayland.
##
## Since 2.0 upstream rofi carries the native Wayland backend (merged from
## the former rofi-wayland fork), so one package serves Sway and other
## wlroots sessions whose configurations call `rofi -show drun`.
##
## The fetch pins `rofi-2.1.2.tar.gz` from the 2.1.2 GitHub release: the
## `meson dist` tarball that, unlike the tag archive, includes the libgwater
## and libnkutils subprojects. Its SHA-256 was computed over bytes downloaded
## from Fedora's source mirror, whose recorded SHA-512 for the same file
## they match; Homebrew records the same SHA-256 for this URL.
##
## Build status: not built.
##
## Meson build. nixpkgs (pkgs/by-name/ro/rofi-unwrapped) exposes
## `waylandSupport` and `x11Support`, both on, and maps them to `-Dwayland`,
## `-Dxcb` and `-Dimdkit`. This recipe builds the Wayland backend only:
## `-Dxcb=disabled` drops libxcb, the xcb-util family, cairo-xcb and
## libstartup-notification, and `-Dimdkit=false` keeps the build from
## picking up a stray xcb-imdkit. The X11 backend is not offered as an option
## because the catalog has no libstartup-notification, xcb-util-xrm or
## xcb-imdkit recipe yet. The `check` unit tests are disabled (the catalog
## has no `check`), and the man pages are the ones shipped in the tarball,
## so pandoc is not needed. flex and bison generate the theme parser.
## nixpkgs also adds librsvg, which lets gdk-pixbuf load SVG icons; the
## catalog has no librsvg recipe yet, so SVG icons do not load.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  RofiVersion* = "2.1.2"
  RofiSourceUrl* =
    "https://github.com/davatorium/rofi/releases/download/" & RofiVersion &
      "/rofi-" & RofiVersion & ".tar.gz"
  RofiSourceHash* =
    "f5321c8babb2c6cbecd133549f33fbeb62aa3051d8c191d62a2fa748f25d75d7"
  RofiSourceRepository* = "https://github.com/davatorium/rofi"
  RofiConfigureOptions* = [
    "wayland=enabled",
    "xcb=disabled",
    "imdkit=false",
    "check=disabled",
  ]
  RofiNativeBuildDeps* = [
    "meson >=0.59",
    "ninja >=1.10",
    "python3",
    "gcc >=11",
    "pkg-config",
    "flex",
    "bison",
    "glib2 >=2.72",
    "wayland-scanner",
  ]
  RofiBuildDeps* = [
    "glib2 >=2.72",
    "cairo",
    "pango",
    "gdk-pixbuf",
    "libxkbcommon >=0.4.1",
    "wayland",
    "wayland-protocols >=1.32",
  ]
  RofiRuntimeDeps* = [
    "glib2 >=2.72",
    "cairo",
    "pango",
    "gdk-pixbuf",
    "libxkbcommon >=0.4.1",
    "wayland",
  ]

package rofiSource:
  versions:
    "2.1.2":
      sourceRevision = RofiVersion
      sourceUrl = RofiSourceUrl
      sourceRepository = RofiSourceRepository

  fetch:
    url: RofiSourceUrl
    sha256: RofiSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.59"
    "ninja >=1.10"
    ## Meson is a Python program; its tarball realization runs
    ## `meson.py` through the `python3` on PATH, and setup fails with exit
    ## 127 without one.
    "python3"
    "gcc >=11"
    ## Every library below is found through pkg-config.
    "pkg-config"
    ## The theme lexer and parser are generated at build time.
    "flex"
    "bison"
    ## `glib-compile-resources` embeds the default theme, and libnkutils
    ## builds a small native helper against GLib.
    "glib2 >=2.72"
    ## Generates the Wayland protocol glue for the Wayland backend.
    "wayland-scanner"

  buildDeps:
    ## GLib, GIO (gio-unix-2.0) and GModule.
    "glib2 >=2.72"
    "cairo"
    ## pango and pangocairo.
    "pango"
    "gdk-pixbuf"
    "libxkbcommon >=0.4.1"
    ## wayland-client and wayland-cursor.
    "wayland"
    ## Upstream's meson.build asks for >= 1.17, but the Wayland backend
    ## always compiles `staging/ext-foreign-toplevel-list`, which first
    ## shipped in wayland-protocols 1.32.
    "wayland-protocols >=1.32"

  config:
    discard

  executable rofi:
    ## `bin/rofi`, its helper scripts, man pages, themes and the plugin
    ## headers and `rofi.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("rofiSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @RofiConfigureOptions,
        wrapMode = "nofallback")
      discard pkg.executable("rofi")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.72"
    "cairo"
    "pango"
    "gdk-pixbuf"
    "libxkbcommon >=0.4.1"
    "wayland"
