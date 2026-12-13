## Source-from-tarball geocode-glib 3.26.4 recipe (libsoup3 / geocode-glib-2.0).

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  GeocodeGlibVersion* = "3.26.4"
  GeocodeGlibSourceUrl* =
    "https://download.gnome.org/sources/geocode-glib/3.26/geocode-glib-" &
      GeocodeGlibVersion & ".tar.xz"
  GeocodeGlibSourceHash* =
    "2d9a6826d158470449a173871221596da0f83ebdcff98b90c7049089056a37aa"
  GeocodeGlibSourceRepository* = "https://gitlab.gnome.org/GNOME/geocode-glib"

package geocodeGlibSource:
  versions:
    "3.26.4":
      sourceRevision = GeocodeGlibVersion
      sourceUrl = GeocodeGlibSourceUrl
      sourceRepository = GeocodeGlibSourceRepository

  fetch:
    url: GeocodeGlibSourceUrl
    sha256: GeocodeGlibSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"

  buildDeps:
    "glib2 >=2.56"
    "json-glib >=1.4"
    "libsoup3 >=3.0"

  config:
    discard

  library libGeocodeGlib:
    discard

  build:
    setCurrentOwningPackageOverride("geocodeGlibSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("json-glib", "usr", "lib"),
        sourcePackageInstallPath("libsoup3", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "soup2=false",
          "enable-introspection=false",
          "enable-gtk-doc=false",
          "enable-installed-tests=false",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.library("libGeocodeGlib")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.56"
    "json-glib >=1.4"
    "libsoup3 >=3.0"
