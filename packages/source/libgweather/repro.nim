## Source-from-tarball libgweather 4.4.4 recipe (`gweather4`).

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  LibgweatherVersion* = "4.4.4"
  LibgweatherSourceUrl* =
    "https://download.gnome.org/sources/libgweather/4.4/libgweather-" &
      LibgweatherVersion & ".tar.xz"
  LibgweatherSourceHash* =
    "7017677753cdf7d1fdc355e4bfcdb1eba8369793a8df24d241427a939cbf4283"
  LibgweatherSourceRepository* = "https://gitlab.gnome.org/GNOME/libgweather"

package libgweatherSource:
  versions:
    "4.4.4":
      sourceRevision = LibgweatherVersion
      sourceUrl = LibgweatherSourceUrl
      sourceRepository = LibgweatherSourceRepository

  fetch:
    url: LibgweatherSourceUrl
    sha256: LibgweatherSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "python3 >=3.10"
    "gettext"
    "glib2 >=2.68"

  buildDeps:
    "glib2 >=2.68"
    "glib2-introspection"
    "python-gobject"
    "geocode-glib >=3.26.4"
    "libsoup3 >=3.0"
    "libxml2"
    "json-glib >=1.4"

  config:
    discard

  library libGweather:
    discard

  build:
    setCurrentOwningPackageOverride("libgweatherSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("geocode-glib", "usr", "lib"),
        sourcePackageInstallPath("libsoup3", "usr", "lib"),
        sourcePackageInstallPath("libxml2", "usr", "lib"),
        sourcePackageInstallPath("json-glib", "usr", "lib"),
      ]
      let pyGobject = sourcePackageInstallRoot("python-gobject")
      let glibIntro = sourcePackageInstallRoot("glib2-introspection")
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "soup2=false",
          "gtk_doc=false",
          "introspection=false",
          "enable_vala=false",
          "tests=false",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
          ("PYTHONPATH", pyGobject & "/usr/lib/python3/site-packages:" &
            pyGobject & "/usr/lib/python3.13/site-packages:" &
            pyGobject & "/usr/lib/python3.12/site-packages"),
          ("GI_TYPELIB_PATH", glibIntro & "/usr/lib/girepository-1.0"),
        ])
      discard pkg.library("libGweather")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.68"
    "geocode-glib >=3.26.4"
    "libsoup3 >=3.0"
    "libxml2"
    "json-glib >=1.4"
