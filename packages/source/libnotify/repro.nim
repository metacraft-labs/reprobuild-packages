## Source-from-tarball libnotify 0.8.9 recipe.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  LibnotifyVersion* = "0.8.9"
  LibnotifySourceUrl* =
    "https://download.gnome.org/sources/libnotify/0.8/libnotify-" &
      LibnotifyVersion & ".tar.xz"
  LibnotifySourceHash* =
    "c906bb084027ea512f94a60fbfc0cc8d4f17e4b4d525bed370d07a6d8714c923"
  LibnotifySourceRepository* = "https://gitlab.gnome.org/GNOME/libnotify"

package libnotifySource:
  versions:
    "0.8.9":
      sourceRevision = LibnotifyVersion
      sourceUrl = LibnotifySourceUrl
      sourceRepository = LibnotifySourceRepository

  fetch:
    url: LibnotifySourceUrl
    sha256: LibnotifySourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "glib2 >=2.62"

  buildDeps:
    "glib2 >=2.62"
    "gdk-pixbuf >=2.40"

  config:
    discard

  library libNotify:
    discard

  executable notifySend:
    discard

  build:
    setCurrentOwningPackageOverride("libnotifySource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "tests=false",
          "introspection=disabled",
          "man=false",
          "gtk_doc=false",
          "docbook_docs=disabled",
        ],
        extraEnv = @[
          ("LDFLAGS", "-Wl,-rpath-link," &
            sourcePackageInstallPath("gdk-pixbuf", "usr", "lib")),
        ])
      discard pkg.library("libNotify")
      discard pkg.executable("notifySend")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.62"
    "gdk-pixbuf >=2.40"
