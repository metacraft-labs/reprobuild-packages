## Source-from-tarball gnome-autoar 0.4.5 recipe (`gnome-autoar-0`, gtk=false).
##
## Required by nautilus 47 for archive extraction and compression.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  GnomeAutoarVersion* = "0.4.5"
  GnomeAutoarSourceUrl* =
    "https://download.gnome.org/sources/gnome-autoar/0.4/gnome-autoar-" &
      GnomeAutoarVersion & ".tar.xz"
  GnomeAutoarSourceHash* =
    "838c5306fc38bfaa2f23abe24262f4bf15771e3303fb5dcb74f5b9c7a615dabe"
  GnomeAutoarSourceRepository* = "https://gitlab.gnome.org/GNOME/gnome-autoar"

package gnomeAutoarSource:
  versions:
    "0.4.5":
      sourceRevision = GnomeAutoarVersion
      sourceUrl = GnomeAutoarSourceUrl
      sourceRepository = GnomeAutoarSourceRepository

  fetch:
    url: GnomeAutoarSourceUrl
    sha256: GnomeAutoarSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "glib2 >=2.56"

  buildDeps:
    "glib2 >=2.56"
    "libarchive >=3.4"

  config:
    discard

  library libGnomeAutoar:
    discard

  build:
    setCurrentOwningPackageOverride("gnomeAutoarSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "gtk=false",
          "introspection=disabled",
          "vapi=false",
          "tests=false",
          "gtk_doc=false",
        ],
        extraEnv = @[
          ("LDFLAGS", "-Wl,-rpath-link," &
            sourcePackageInstallPath("libarchive", "usr", "lib")),
        ])
      discard pkg.library("libGnomeAutoar")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.56"
    "libarchive >=3.4"
