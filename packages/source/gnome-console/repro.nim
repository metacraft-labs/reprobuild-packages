## Source-from-tarball gnome-console (kgx) 47.2.1 recipe.
##
## Builds the authentic GTK4 + libadwaita + VTE terminal emulator (`kgx`) for
## the GNOME 47 desktop.

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  GnomeConsoleVersion* = "47.2.1"
  GnomeConsoleSourceUrl* =
    "https://download.gnome.org/sources/gnome-console/47/gnome-console-" &
      GnomeConsoleVersion & ".tar.xz"
  GnomeConsoleSourceHash* =
    "47b1193ef284b91fba81f2514d28b2b949ec3cfdb3a1c56033d3a6be247638d3"
  GnomeConsoleSourceRepository* = "https://gitlab.gnome.org/GNOME/console"

package gnomeConsoleSource:
  versions:
    "47.2.1":
      sourceRevision = GnomeConsoleVersion
      sourceUrl = GnomeConsoleSourceUrl
      sourceRepository = GnomeConsoleSourceRepository

  fetch:
    url: GnomeConsoleSourceUrl
    sha256: GnomeConsoleSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.59"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"
    "glib2 >=2.76"

  buildDeps:
    "glib2 >=2.76"
    "pango >=1.51.2"
    "gtk4 >=4.14"
    "libadwaita >=1.6"
    "vte >=0.77"
    "libgtop >=2.40"
    "pcre2 >=10.32"
    "gsettings-desktop-schemas >=47"

  config:
    discard

  executable kgx:
    discard

  build:
    setCurrentOwningPackageOverride("gnomeConsoleSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("libadwaita", "usr", "lib"),
        sourcePackageInstallPath("vte", "usr", "lib"),
        sourcePackageInstallPath("gtk4", "usr", "lib"),
        sourcePackageInstallPath("libgtop", "usr", "lib"),
        sourcePackageInstallPath("pango", "usr", "lib"),
        sourcePackageInstallPath("cairo", "usr", "lib"),
        sourcePackageInstallPath("pcre2", "usr", "lib"),
        sourcePackageInstallPath("appstream", "usr", "lib"),
        sourcePackageInstallPath("lz4", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "tests=false",
          "devel=false",
        ],
        srcPatches = @[
          "sed -i 's/update_desktop_database: true/update_desktop_database: false/' src/meson.build",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.executable("kgx")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.76"
    "pango >=1.51.2"
    "gtk4 >=4.14"
    "libadwaita >=1.6"
    "vte >=0.77"
    "libgtop >=2.40"
    "pcre2 >=10.32"
    "gsettings-desktop-schemas >=47"
