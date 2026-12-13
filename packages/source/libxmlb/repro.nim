## Source-from-tarball libxmlb 0.3.21 recipe.
##
## Required by AppStream (consumed by libadwaita).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibxmlbVersion* = "0.3.21"
  LibxmlbSourceUrl* =
    "https://github.com/hughsie/libxmlb/releases/download/" &
      LibxmlbVersion & "/libxmlb-" & LibxmlbVersion & ".tar.xz"
  LibxmlbSourceHash* =
    "642343c9b3eca5c234ef83d3d5f6307c78d024f2545f3cc2fa252c9e14e4efd1"
  LibxmlbSourceRepository* = "https://github.com/hughsie/libxmlb"

package libxmlbSource:
  versions:
    "0.3.21":
      sourceRevision = LibxmlbVersion
      sourceUrl = LibxmlbSourceUrl
      sourceRepository = LibxmlbSourceRepository

  fetch:
    url: LibxmlbSourceUrl
    sha256: LibxmlbSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    "python3 >=3.10"

  buildDeps:
    "glib2 >=2.56"
    "xz"
    "zstd"

  config:
    discard

  library libXmlb:
    discard

  build:
    setCurrentOwningPackageOverride("libxmlbSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[
          "libdir=lib",
          "gtkdoc=false",
          "introspection=false",
          "tests=false",
          "stemmer=false",
          "lzma=enabled",
          "zstd=enabled",
        ])
      discard pkg.library("libXmlb")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.56"
    "xz"
    "zstd"
