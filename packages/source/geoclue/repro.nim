## Source-from-tarball geoclue 2.7.2 recipe (`libgeoclue-2.0` client library).
##
## Built with `libgeoclue=true` and `enable-backend=false` so GNOME Settings
## Daemon links cleanly against `libgeoclue-2.0` without pulling in
## ModemManager, Avahi, or legacy wireless daemon dependencies.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GeoclueVersion* = "2.7.2"
  GeoclueSourceUrl* =
    "https://gitlab.freedesktop.org/geoclue/geoclue/-/archive/" &
      GeoclueVersion & "/geoclue-" & GeoclueVersion & ".tar.bz2"
  GeoclueSourceHash* =
    "01d24a44a036769049411899ae83c9a86f73d272cca3df6af5a03bfac32456d2"
  GeoclueSourceRepository* = "https://gitlab.freedesktop.org/geoclue/geoclue"

package geoclueSource:
  versions:
    "2.7.2":
      sourceRevision = GeoclueVersion
      sourceUrl = GeoclueSourceUrl
      sourceRepository = GeoclueSourceRepository

  fetch:
    url: GeoclueSourceUrl
    sha256: GeoclueSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"
    "glib2 >=2.74"

  buildDeps:
    "glib2 >=2.74"

  config:
    discard

  library libGeoclue:
    discard

  build:
    setCurrentOwningPackageOverride("geoclueSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "libgeoclue=true",
          "enable-backend=false",
          "introspection=false",
          "vapi=false",
          "gtk-doc=false",
          "3g-source=false",
          "cdma-source=false",
          "modem-gps-source=false",
          "nmea-source=false",
          "compass=false",
          "demo-agent=false",
        ])
      discard pkg.library("libGeoclue")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.74"
