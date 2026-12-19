## Source-from-tarball UPower 1.90.7 recipe.

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  UpowerVersion* = "1.90.7"
  UpowerSourceUrl* =
    "https://gitlab.freedesktop.org/upower/upower/-/archive/v" &
      UpowerVersion & "/upower-v" & UpowerVersion & ".tar.bz2"
  UpowerSourceHash* =
    "ed1869c2c06fe30e3f5ce29c2835cfe885176bc5806e4f194745560aec7291e6"
  UpowerSourceRepository* = "https://gitlab.freedesktop.org/upower/upower"

package upowerSource:
  versions:
    "1.90.7":
      sourceRevision = "v" & UpowerVersion
      sourceUrl = UpowerSourceUrl
      sourceRepository = UpowerSourceRepository

  fetch:
    url: UpowerSourceUrl
    sha256: UpowerSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.60"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gettext"
    "glib2 >=2.66"

  buildDeps:
    "glib2 >=2.66"
    "libgudev >=238"
    "polkit >=0.120"
    "systemd"

  config:
    discard

  library libUpowerGlib:
    discard

  executable upower:
    discard

  build:
    setCurrentOwningPackageOverride("upowerSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("libgudev", "usr", "lib"),
        sourcePackageInstallPath("polkit", "usr", "lib"),
        sourcePackageInstallPath("systemd", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "man=false",
          "gtk-doc=false",
          "introspection=disabled",
          "idevice=disabled",
          "polkit=enabled",
          "os_backend=linux",
          "udevrulesdir=/usr/lib/udev/rules.d",
          "udevhwdbdir=/usr/lib/udev/hwdb.d",
          "systemdsystemunitdir=/usr/lib/systemd/system",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.library("libUpowerGlib")
      discard pkg.executable("upower")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.66"
    "libgudev >=238"
    "polkit >=0.120"
    "systemd"
