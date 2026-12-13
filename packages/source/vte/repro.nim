## Source-from-tarball VTE 0.78.7 recipe (GTK4-only build for GNOME 47).
##
## Builds `libvte-2.91-gtk4.so` and `vte-2.91-gtk4.pc` required by
## gnome-console (kgx).

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  VteVersion* = "0.78.7"
  VteSourceUrl* =
    "https://download.gnome.org/sources/vte/0.78/vte-" &
      VteVersion & ".tar.xz"
  VteSourceHash* =
    "6fd1edc332d9f9519ce4c0f07135fdf72d64dfd990dc4fabc6ce91b1b7e83dd0"
  VteSourceRepository* = "https://gitlab.gnome.org/GNOME/vte"

package vteSource:
  versions:
    "0.78.7":
      sourceRevision = VteVersion
      sourceUrl = VteSourceUrl
      sourceRepository = VteSourceRepository

  fetch:
    url: VteSourceUrl
    sha256: VteSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.63"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "python3 >=3.10"
    "gettext"
    "glib2 >=2.72"

  buildDeps:
    "glib2 >=2.72"
    "cairo >=1.16"
    "pango >=1.48"
    "pcre2 >=10.21"
    "lz4 >=1.9"
    "fribidi >=1.0"
    "gnutls >=3.6"
    "gtk4 >=4.12"
    "icu"
    "systemd"

  config:
    discard

  library libVte:
    discard

  build:
    setCurrentOwningPackageOverride("vteSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("gtk4", "usr", "lib"),
        sourcePackageInstallPath("pango", "usr", "lib"),
        sourcePackageInstallPath("cairo", "usr", "lib"),
        sourcePackageInstallPath("gdk-pixbuf", "usr", "lib"),
        sourcePackageInstallPath("graphene", "usr", "lib"),
        sourcePackageInstallPath("harfbuzz", "usr", "lib"),
        sourcePackageInstallPath("fribidi", "usr", "lib"),
        sourcePackageInstallPath("lz4", "usr", "lib"),
        sourcePackageInstallPath("pcre2", "usr", "lib"),
        sourcePackageInstallPath("gnutls", "usr", "lib"),
        sourcePackageInstallPath("icu", "usr", "lib"),
        sourcePackageInstallPath("systemd", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "gtk3=false",
          "gtk4=true",
          "gir=false",
          "vapi=false",
          "glade=false",
          "docs=false",
          "fribidi=true",
          "gnutls=true",
          "icu=true",
          "_systemd=true",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.library("libVte")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.72"
    "cairo >=1.16"
    "pango >=1.48"
    "pcre2 >=10.21"
    "lz4 >=1.9"
    "fribidi >=1.0"
    "gnutls >=3.6"
    "gtk4 >=4.12"
    "icu"
    "systemd"
