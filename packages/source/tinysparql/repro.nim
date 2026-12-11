## Source-from-tarball TinySPARQL 3.8.2 recipe (GNOME 47 series).
##
## Exports `tracker-sparql-3.0` and `tinysparql-3.0` pkg-config files required
## by nautilus 47.

import std/[sequtils, strutils]
import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  TinysparqlVersion* = "3.8.2"
  TinysparqlSourceUrl* =
    "https://download.gnome.org/sources/tinysparql/3.8/tinysparql-" &
      TinysparqlVersion & ".tar.xz"
  TinysparqlSourceHash* =
    "bb8643386c8edc591a03205d4a0eda661dcdd2094473bffb9bbdb94e93589cb2"
  TinysparqlSourceRepository* = "https://gitlab.gnome.org/GNOME/tinysparql"

package tinysparqlSource:
  versions:
    "3.8.2":
      sourceRevision = TinysparqlVersion
      sourceUrl = TinysparqlSourceUrl
      sourceRepository = TinysparqlSourceRepository

  fetch:
    url: TinysparqlSourceUrl
    sha256: TinysparqlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.62"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "python3 >=3.10"
    "gettext"
    "glib2 >=2.56"

  buildDeps:
    "glib2 >=2.56"
    "sqlite"
    "json-glib >=1.4"
    "libxml2"
    "icu"
    "dbus"
    "libsoup3 >=3.0"
    "systemd"

  config:
    discard

  library libTinysparql:
    discard

  executable tinysparql:
    discard

  build:
    setCurrentOwningPackageOverride("tinysparqlSource")
    try:
      let rpathDirs = @[
        sourcePackageInstallPath("sqlite", "usr", "lib"),
        sourcePackageInstallPath("json-glib", "usr", "lib"),
        sourcePackageInstallPath("libxml2", "usr", "lib"),
        sourcePackageInstallPath("icu", "usr", "lib"),
        sourcePackageInstallPath("dbus", "usr", "lib"),
        sourcePackageInstallPath("libsoup3", "usr", "lib"),
        sourcePackageInstallPath("systemd", "usr", "lib"),
      ]
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "docs=false",
          "man=false",
          "tests=false",
          "introspection=disabled",
          "vapi=disabled",
          "avahi=disabled",
          "stemmer=disabled",
          "bash_completion=false",
          "unicode_support=icu",
          "systemd_user_services=true",
          "systemd_user_services_dir=/usr/lib/systemd/user",
        ],
        extraEnv = @[
          ("LDFLAGS", rpathDirs.mapIt("-Wl,-rpath-link," & it).join(" ")),
        ])
      discard pkg.library("libTinysparql")
      discard pkg.executable("tinysparql")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.56"
    "sqlite"
    "json-glib >=1.4"
    "libxml2"
    "icu"
    "dbus"
    "libsoup3 >=3.0"
    "systemd"
