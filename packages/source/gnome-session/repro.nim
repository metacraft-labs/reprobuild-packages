## Source-from-tarball gnome-session 49.3 recipe.
##
## GNOME Session 49.x uses GTK4/gnome-desktop-4 and systemd user session
## management cleanly without legacy GTK3 or gnome-desktop-3.0 dependencies,
## while shipping the standard systemd session targets
## (`gnome-session-wayland@.target`, `gnome-session-basic-services.target`
## requiring `org.gnome.Shell.target`) compatible with GNOME Shell 47 and
## GDM 47 on Wayland.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  GnomeSessionVersion* = "49.3"
  GnomeSessionSourceUrl* =
    "https://download.gnome.org/sources/gnome-session/49/gnome-session-" &
      GnomeSessionVersion & ".tar.xz"
  GnomeSessionSourceHash* =
    "b424a90cfe51de4941b791a5102aeaadb2c62c185522a21f71cb485270053fe1"
  GnomeSessionSourceRepository* =
    "https://gitlab.gnome.org/GNOME/gnome-session"

package gnomeSessionSource:
  versions:
    "49.3":
      sourceRevision = GnomeSessionVersion
      sourceUrl = GnomeSessionSourceUrl
      sourceRepository = GnomeSessionSourceRepository

  fetch:
    url: GnomeSessionSourceUrl
    sha256: GnomeSessionSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"

  buildDeps:
    "glib2 >=2.76"
    "gnome-desktop >=44"
    "systemd"

  config:
    discard

  executable gnomeSession:
    discard

  build:
    setCurrentOwningPackageOverride("gnomeSessionSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "docbook=false",
          "man=false",
          "x11=false",
          "systemduserunitdir=/usr/lib/systemd/user",
        ],
        extraEnv = @[
          ("LDFLAGS", "-Wl,-rpath-link," &
            sourcePackageInstallPath("gnome-desktop", "usr", "lib") &
            " -Wl,-rpath-link," &
            sourcePackageInstallPath("systemd", "usr", "lib")),
        ])
      discard pkg.executable("gnomeSession")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.76"
    "gnome-desktop >=44"
    "systemd"
