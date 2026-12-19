## Source-from-tarball libportal 0.9.1 recipe (GTK4 backend enabled).
##
## Required by nautilus 47 (`libportal` + `libportal-gtk4`).

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  LibportalVersion* = "0.9.1"
  LibportalSourceUrl* =
    "https://github.com/flatpak/libportal/releases/download/" &
      LibportalVersion & "/libportal-" & LibportalVersion & ".tar.xz"
  LibportalSourceHash* =
    "de801ee349ed3c255a9af3c01b1a401fab5b3fc1c35eb2fd7dfb35d4b8194d7f"
  LibportalSourceRepository* = "https://github.com/flatpak/libportal"

package libportalSource:
  versions:
    "0.9.1":
      sourceRevision = LibportalVersion
      sourceUrl = LibportalSourceUrl
      sourceRepository = LibportalSourceRepository

  fetch:
    url: LibportalSourceUrl
    sha256: LibportalSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "glib2 >=2.58"

  buildDeps:
    "glib2 >=2.58"
    "gtk4 >=4.12"

  config:
    discard

  library libPortal:
    discard

  build:
    setCurrentOwningPackageOverride("libportalSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("gtk4", "usr", "lib"),
        sourcePackageInstallPath("pango", "usr", "lib"),
        sourcePackageInstallPath("cairo", "usr", "lib"),
        sourcePackageInstallPath("gdk-pixbuf", "usr", "lib"),
        sourcePackageInstallPath("graphene", "usr", "lib"),
        sourcePackageInstallPath("harfbuzz", "usr", "lib"),
        sourcePackageInstallPath("libepoxy", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "backend-gtk3=disabled",
          "backend-gtk4=enabled",
          "backend-qt5=disabled",
          "backend-qt6=disabled",
          "introspection=false",
          "vapi=false",
          "docs=false",
          "tests=false",
          "portal-tests=false",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.library("libPortal")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.58"
    "gtk4 >=4.12"
