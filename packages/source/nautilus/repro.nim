## Source-from-tarball Nautilus (GNOME Files) 47.6 recipe.
##
## Built with `extensions=false`, `docs=false`, `introspection=false`,
## `packagekit=false`, `selinux=false`, `cloudproviders=false`, `tests=none`
## for a clean pure-GTK4 GNOME 47 file manager closure.

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  NautilusVersion* = "47.6"
  NautilusSourceUrl* =
    "https://download.gnome.org/sources/nautilus/47/nautilus-" &
      NautilusVersion & ".tar.xz"
  NautilusSourceHash* =
    "cda3f3ef758c682259cec0be96bc6515c03ecd298b798073ad6f03b0faa7c710"
  NautilusSourceRepository* = "https://gitlab.gnome.org/GNOME/nautilus"

package nautilusSource:
  versions:
    "47.6":
      sourceRevision = NautilusVersion
      sourceUrl = NautilusSourceUrl
      sourceRepository = NautilusSourceRepository

  fetch:
    url: NautilusSourceUrl
    sha256: NautilusSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.59"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"
    "glib2 >=2.79"

  buildDeps:
    "glib2 >=2.79"
    "gtk4 >=4.15.2"
    "libadwaita >=1.6"
    "gnome-desktop >=44"
    "gnome-autoar >=0.4.4"
    "libportal >=0.7"
    "tinysparql >=3.8"
    "wayland >=1.22"
    "gsettings-desktop-schemas >=47"

  config:
    discard

  executable nautilus:
    discard

  build:
    setCurrentOwningPackageOverride("nautilusSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("libadwaita", "usr", "lib"),
        sourcePackageInstallPath("gtk4", "usr", "lib"),
        sourcePackageInstallPath("gnome-desktop", "usr", "lib"),
        sourcePackageInstallPath("gnome-autoar", "usr", "lib"),
        sourcePackageInstallPath("libarchive", "usr", "lib"),
        sourcePackageInstallPath("libportal", "usr", "lib"),
        sourcePackageInstallPath("tinysparql", "usr", "lib"),
        sourcePackageInstallPath("appstream", "usr", "lib"),
        sourcePackageInstallPath("pango", "usr", "lib"),
        sourcePackageInstallPath("cairo", "usr", "lib"),
        sourcePackageInstallPath("gdk-pixbuf", "usr", "lib"),
        sourcePackageInstallPath("wayland", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "extensions=false",
          "docs=false",
          "introspection=false",
          "packagekit=false",
          "selinux=false",
          "cloudproviders=false",
          "tests=none",
        ],
        srcPatches = @[
          "sed -i 's/update_desktop_database: true/update_desktop_database: false/' src/meson.build",
        ],
        extraEnv = @[
          ("CFLAGS", "-Wno-error=missing-include-dirs -I" &
            sourcePackageInstallPath(
              "gsettings-desktop-schemas", "usr", "include",
              "gsettings-desktop-schemas")),
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.executable("nautilus")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.79"
    "gtk4 >=4.15.2"
    "libadwaita >=1.6"
    "gnome-desktop >=44"
    "gnome-autoar >=0.4.4"
    "libportal >=0.7"
    "tinysparql >=3.8"
    "wayland >=1.22"
    "gsettings-desktop-schemas >=47"
