## Source-from-tarball AppStream 1.0.6 recipe.
##
## Required by libadwaita 1.6 for application metadata / about-dialog support.
## Built with minimal desktop options (matching libadwaita upstream defaults:
## stemming=false, systemd=false, gir=false, apidocs=false, install-docs=false,
## svg-support=false).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
import ../source_recipe_paths

const
  AppstreamVersion* = "1.0.6"
  AppstreamSourceUrl* =
    "https://www.freedesktop.org/software/appstream/releases/AppStream-" &
      AppstreamVersion & ".tar.xz"
  AppstreamSourceHash* =
    "db4439db6a33de3ca1041473501610844ddf1b72ae23016c05242c681c380b4d"
  AppstreamSourceRepository* = "https://github.com/ximion/appstream"

package appstreamSource:
  versions:
    "1.0.6":
      sourceRevision = "v" & AppstreamVersion
      sourceUrl = AppstreamSourceUrl
      sourceRepository = AppstreamSourceRepository

  fetch:
    url: AppstreamSourceUrl
    sha256: AppstreamSourceHash
    # Upstream tarball entries are prefixed `./AppStream-1.0.6/`.
    extractStrip: 2

  nativeBuildDeps:
    "meson >=0.62"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "gperf"
    "gettext"

  buildDeps:
    "glib2 >=2.62"
    "curl >=7.62"
    "libxml2"
    "libyaml >=0.2"
    "libxmlb >=0.3.14"
    "zstd"

  config:
    discard

  library libAppstream:
    discard

  executable appstreamcli:
    discard

  build:
    setCurrentOwningPackageOverride("appstreamSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "systemd=false",
          "stemming=false",
          "apidocs=false",
          "install-docs=false",
          "docs=false",
          "svg-support=false",
          "gir=false",
          "vapi=false",
          "compose=false",
          "zstd-support=true",
        ],
        srcPatches = @[
          "sed -i \"/^metainfo_i18n = i18n\\.itstool_join(/,/^)/{ s/^metainfo_i18n = .*/metainfo_i18n = files('org.freedesktop.appstream.cli.metainfo.xml')/; /^    /d; /^)$/d; }\" src/data/meson.build",
          "sed -i \"\\|^subdir('docs/')$|d\" src/meson.build",
        ],
        extraEnv = @[
          ("LDFLAGS", "-Wl,-rpath-link," &
            sourcePackageInstallPath("libxmlb", "usr", "lib") &
            " -Wl,-rpath-link," &
            sourcePackageInstallPath("libyaml", "usr", "lib") &
            " -Wl,-rpath-link," &
            sourcePackageInstallPath("libxml2", "usr", "lib") &
            " -Wl,-rpath-link," &
            sourcePackageInstallPath("curl", "usr", "lib") &
            " -Wl,-rpath-link," &
            sourcePackageInstallPath("zstd", "usr", "lib")),
        ])
      discard pkg.library("libAppstream")
      discard pkg.executable("appstreamcli")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.62"
    "curl >=7.62"
    "libxml2"
    "libyaml >=0.2"
    "libxmlb >=0.3.14"
    "zstd"
