## Adwaita fonts 51.0 (Adwaita Sans and Adwaita Mono), GNOME's UI fonts.
##
## GNOME 48 and later use Adwaita Sans as the interface font and Adwaita Mono
## as the monospace font. The release tarball is a meson project that only
## installs six prebuilt TrueType files (`sans/AdwaitaSans-{Regular,Italic}`,
## variable fonts derived from Inter, and `mono/AdwaitaMono-{Regular,Italic,
## Bold,BoldItalic}`, an Iosevka build) into `share/fonts/Adwaita`. Nothing
## is compiled.
##
## Digest: published by upstream, in `adwaita-fonts-51.0.sha256sum` beside
## the tarball on download.gnome.org, and checked against the downloaded
## bytes. Nixpkgs pins the same digest.
##
## Verification: not built. A path-provisioned `repro build` stops before the
## recipe runs: the engine cannot choose between its `meson` realizations
## (`bin/meson` and `meson.py`), and the adwaita-icon-theme recipe stops
## at the same point.
##
## Prior art. Nixpkgs (`pkgs/by-name/ad/adwaita-fonts/package.nix`) fetches
## the same tarball and runs upstream's meson install with meson and ninja,
## with no override options; this recipe does the same, so the fonts land in
## `share/fonts/Adwaita` exactly as upstream installs them. The project has no
## meson options and ships no fontconfig conf file; fontconfig scans
## `share/fonts` recursively. Spack has no package for these fonts.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AdwaitaFontsUrl =
    "https://download.gnome.org/sources/adwaita-fonts/51/adwaita-fonts-51.0.tar.xz"

package adwaitaFontsSource:
  versions:
    "51.0":
      sourceRevision = "51.0"
      sourceUrl = AdwaitaFontsUrl
      sourceRepository = "https://gitlab.gnome.org/GNOME/adwaita-fonts"

  fetch:
    url: AdwaitaFontsUrl
    sha256: "fa104ae2c1b96580d322f563ffe8b2dfca5296b0eca4971efd2d8011405123d2"
    extractStrip: 1

  nativeBuildDeps:
    ## meson.build declares no language and only calls `install_data`.
    "meson >=0.55"
    "ninja >=1.10"

  buildDeps:
    discard

  config:
    discard

  files fonts:
    ## `share/fonts/Adwaita/{AdwaitaSans,AdwaitaMono}-*.ttf`, found by
    ## fontconfig's recursive scan of `share/fonts`.
    discard

  build:
    setCurrentOwningPackageOverride("adwaitaFontsSource")
    try:
      let pkg = meson_package(srcDir = "./src", configureOptions = @[])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
