## Source-from-tarball gnome-settings-daemon 49.1 recipe.
##
## GNOME Settings Daemon 49.x dropped legacy GTK3, gnome-desktop-3.0, and
## libwacom dependencies, linking directly against gnome-desktop-4, gcr-4,
## colord, polkit, upower, libnotify, libgweather, geocode-glib, libgeoclue,
## libcanberra, pulseaudio, and systemd.

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  GnomeSettingsDaemonVersion* = "49.1"
  GnomeSettingsDaemonSourceUrl* =
    "https://download.gnome.org/sources/gnome-settings-daemon/49/gnome-settings-daemon-" &
      GnomeSettingsDaemonVersion & ".tar.xz"
  GnomeSettingsDaemonSourceHash* =
    "2a9957fc4f91c3b9127b49484179bef485120d9c1c208e44d44e6a746e6cc1c1"
  GnomeSettingsDaemonSourceRepository* =
    "https://gitlab.gnome.org/GNOME/gnome-settings-daemon"

package gnomeSettingsDaemonSource:
  versions:
    "49.1":
      sourceRevision = GnomeSettingsDaemonVersion
      sourceUrl = GnomeSettingsDaemonSourceUrl
      sourceRepository = GnomeSettingsDaemonSourceRepository

  fetch:
    url: GnomeSettingsDaemonSourceUrl
    sha256: GnomeSettingsDaemonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"
    "perl"
    "glib2 >=2.58"

  buildDeps:
    "glib2 >=2.58"
    "gnome-desktop >=44"
    "gsettings-desktop-schemas >=47"
    "geocode-glib >=3.26.4"
    "libgweather >=4.4"
    "geoclue >=2.7"
    "libnotify >=0.8"
    "upower >=1.90"
    "libcanberra"
    "pulseaudio"
    "alsa-lib"
    "polkit >=0.120"
    "gcr >=4.3"
    "colord >=1.4.5"
    "libgudev >=238"
    "systemd"
    "libx11"
    "libxfixes"
    "fontconfig"

  config:
    discard

  files gsdPlugins:
    discard

  build:
    setCurrentOwningPackageOverride("gnomeSettingsDaemonSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("gnome-desktop", "usr", "lib"),
        sourcePackageInstallPath("geocode-glib", "usr", "lib"),
        sourcePackageInstallPath("libgweather", "usr", "lib"),
        sourcePackageInstallPath("geoclue", "usr", "lib"),
        sourcePackageInstallPath("libnotify", "usr", "lib"),
        sourcePackageInstallPath("upower", "usr", "lib"),
        sourcePackageInstallPath("libcanberra", "usr", "lib"),
        sourcePackageInstallPath("pulseaudio", "usr", "lib"),
        sourcePackageInstallPath("alsa-lib", "usr", "lib"),
        sourcePackageInstallPath("polkit", "usr", "lib"),
        sourcePackageInstallPath("gcr", "usr", "lib"),
        sourcePackageInstallPath("colord", "usr", "lib"),
        sourcePackageInstallPath("libgudev", "usr", "lib"),
        sourcePackageInstallPath("systemd", "usr", "lib"),
        sourcePackageInstallPath("libsoup3", "usr", "lib"),
        sourcePackageInstallPath("json-glib", "usr", "lib"),
        sourcePackageInstallPath("libxml2", "usr", "lib"),
        sourcePackageInstallPath("gdk-pixbuf", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "udev_dir=/usr/lib/udev",
          "systemd=true",
          "elogind=false",
          "alsa=true",
          "gudev=true",
          "cups=false",
          "network_manager=false",
          "rfkill=true",
          "smartcard=false",
          "usb-protection=false",
          "wwan=false",
          "gcr3=false",
          "colord=true",
          "x11=false",
          "xwayland=true",
        ],
        srcPatches = @[
          "cp -a src/subprojects/gvc src/vendor_gvc && rm -rf src/vendor_gvc/.gitlab-ci",
          "sed -i \"/^project(/,/^)/d; /is_subproject/d; s|cdata|gvc_cdata|g; s|get_option('pkglibdir')|''|g; s|get_option('pkgdatadir')|''|g; s|get_option('package_name')|meson.project_name()|g; s|get_option('package_version')|meson.project_version()|g; s|get_option('alsa')|enable_alsa|g; s|get_option('static')|true|g; s|get_option('introspection')|false|g\" src/vendor_gvc/meson.build",
          "sed -i \"/^libgvc = subproject(/,/^libgvc_dep = libgvc/{ s/^libgvc = subproject(.*/subdir('vendor_gvc')/; /^subdir('vendor_gvc')/!d; }; /NetworkManager support is not optional/d\" src/meson.build",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.files("gsdPlugins")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.58"
    "gnome-desktop >=44"
    "gsettings-desktop-schemas >=47"
    "geocode-glib >=3.26.4"
    "libgweather >=4.4"
    "geoclue >=2.7"
    "libnotify >=0.8"
    "upower >=1.90"
    "libcanberra"
    "pulseaudio"
    "alsa-lib"
    "polkit >=0.120"
    "gcr >=4.3"
    "colord >=1.4.5"
    "libgudev >=238"
    "systemd"
