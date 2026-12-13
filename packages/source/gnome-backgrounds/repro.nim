## Source-from-tarball gnome-backgrounds 47.0 recipe.
##
## Installs the official GNOME 47 desktop wallpaper assets and XML background
## metadata under `/usr/share/backgrounds/gnome` and
## `/usr/share/gnome-background-properties`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GnomeBackgroundsVersion* = "47.0"
  GnomeBackgroundsSourceUrl* =
    "https://download.gnome.org/sources/gnome-backgrounds/47/gnome-backgrounds-" &
      GnomeBackgroundsVersion & ".tar.xz"
  GnomeBackgroundsSourceHash* =
    "874a4a39c4261736f6a854722833400b612441c4681aa5982d90b15abc9c91fd"
  GnomeBackgroundsSourceRepository* =
    "https://gitlab.gnome.org/GNOME/gnome-backgrounds"

package gnomeBackgroundsSource:
  versions:
    "47.0":
      sourceRevision = GnomeBackgroundsVersion
      sourceUrl = GnomeBackgroundsSourceUrl
      sourceRepository = GnomeBackgroundsSourceRepository

  fetch:
    url: GnomeBackgroundsSourceUrl
    sha256: GnomeBackgroundsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.50"
    "ninja >=1.10"
    "gettext"

  buildDeps:
    discard

  config:
    discard

  files backgroundAssets:
    discard

  build:
    setCurrentOwningPackageOverride("gnomeBackgroundsSource")
    try:
      let pkg = meson_package(srcDir = "./src", configureOptions = @[])
      discard pkg.files("backgroundAssets")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
