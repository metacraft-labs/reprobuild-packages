## Source-from-tarball libadwaita 1.6.10 recipe (GNOME 47 series).
##
## Provides the GTK4 GNOME HIG widget library (`libadwaita-1.so`) required by
## gnome-console (kgx), nautilus, and modern GNOME 47 applications.

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  LibadwaitaVersion* = "1.6.10"
  LibadwaitaSourceUrl* =
    "https://download.gnome.org/sources/libadwaita/1.6/libadwaita-" &
      LibadwaitaVersion & ".tar.xz"
  LibadwaitaSourceHash* =
    "714a486e748e1b7de29101436fba3bbb61f74997f373c6af9651e23e859eb1f6"
  LibadwaitaSourceRepository* = "https://gitlab.gnome.org/GNOME/libadwaita"

package libadwaitaSource:
  versions:
    "1.6.10":
      sourceRevision = LibadwaitaVersion
      sourceUrl = LibadwaitaSourceUrl
      sourceRepository = LibadwaitaSourceRepository

  fetch:
    url: LibadwaitaSourceUrl
    sha256: LibadwaitaSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.59"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "python3 >=3.10"
    "gettext"
    "sassc"
    "glib2 >=2.76"

  buildDeps:
    "glib2 >=2.76"
    "gtk4 >=4.15.2"
    "fribidi"
    "appstream >=1.0"

  config:
    discard

  library libAdwaita:
    discard

  build:
    setCurrentOwningPackageOverride("libadwaitaSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("gtk4", "usr", "lib"),
        sourcePackageInstallPath("appstream", "usr", "lib"),
        sourcePackageInstallPath("fribidi", "usr", "lib"),
        sourcePackageInstallPath("pango", "usr", "lib"),
        sourcePackageInstallPath("cairo", "usr", "lib"),
        sourcePackageInstallPath("gdk-pixbuf", "usr", "lib"),
        sourcePackageInstallPath("graphene", "usr", "lib"),
        sourcePackageInstallPath("harfbuzz", "usr", "lib"),
        sourcePackageInstallPath("libepoxy", "usr", "lib"),
        sourcePackageInstallPath("libxmlb", "usr", "lib"),
        sourcePackageInstallPath("libyaml", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "introspection=disabled",
          "vapi=false",
          "gtk_doc=false",
          "tests=false",
          "examples=false",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.library("libAdwaita")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.76"
    "gtk4 >=4.15.2"
    "fribidi"
    "appstream >=1.0"
