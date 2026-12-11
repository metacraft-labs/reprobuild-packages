## Source-from-tarball libgtop 2.41.5 recipe.
##
## Required by gnome-console (kgx) for foreground process inspection in tabs.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibgtopVersion* = "2.41.5"
  LibgtopSourceUrl* =
    "https://download.gnome.org/sources/libgtop/2.41/libgtop-" &
      LibgtopVersion & ".tar.xz"
  LibgtopSourceHash* =
    "e23e58345c8cd4db99138ca4fd68ea9030f8f68f74cca9d5a88dd480e5d42482"
  LibgtopSourceRepository* = "https://gitlab.gnome.org/GNOME/libgtop"

package libgtopSource:
  versions:
    "2.41.5":
      sourceRevision = LibgtopVersion
      sourceUrl = LibgtopSourceUrl
      sourceRepository = LibgtopSourceRepository

  fetch:
    url: LibgtopSourceUrl
    sha256: LibgtopSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "gcc >=11"
    "make >=4.0"
    "pkg-config"
    "gettext"
    "perl"

  buildDeps:
    "glib2 >=2.56"

  config:
    discard

  library libGtop:
    discard

  build:
    setCurrentOwningPackageOverride("libgtopSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @[
          "--libdir=/usr/lib",
          "--without-x",
          "--disable-gtk-doc",
          "--enable-introspection=no",
          "--disable-static",
        ])
      discard pkg.library("libGtop")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.56"
