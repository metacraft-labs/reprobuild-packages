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
## Verification: built in the cloud sandbox (V2): `repro build` with
## `--tool-provisioning=path` and `--tool-provisioning-for meson=tarball`,
## then `fc-list`, `fc-match` and `fc-scan` against a `fonts.conf` whose only
## `<dir>` is the install mirror's `usr/share/fonts`.
##
## Prior art. Nixpkgs (`pkgs/by-name/ad/adwaita-fonts/package.nix`) fetches
## the same tarball and runs upstream's meson install with meson and ninja,
## with no override options; this recipe does the same, so the fonts land in
## `usr/share/fonts/Adwaita` of the install mirror exactly as upstream
## installs them, where the catalog's fontconfig (prefix `/usr`) scans. The
## project has no meson options and ships no fontconfig conf file; fontconfig
## finds the fonts with none (checked with `fc-list` and `fc-match`). Spack
## has no package for these fonts.
##
## Upstream's `meson.build` installs only the fonts. The OFL requires its
## notice (here with the Inter and Iosevka copyrights) to accompany every
## copy, so the recipe adds one `install_data` call that installs `LICENSE`
## as `usr/share/licenses/adwaita-fonts/LICENSE`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LicenseInstall* =
    "install_data('LICENSE', install_dir: " &
    "join_paths(datadir, 'licenses', 'adwaita-fonts'))"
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
    ## meson is a Python program: its tarball realization runs `meson.py`
    ## through `/usr/bin/env python3`, so the interpreter must be on the
    ## build's PATH (as cairo and fribidi declare it).
    "python3 >=3.10"

  buildDeps:
    discard

  config:
    discard

  files fonts:
    ## `usr/share/fonts/Adwaita/{AdwaitaSans,AdwaitaMono}-*.ttf` and
    ## `usr/share/licenses/adwaita-fonts/LICENSE` in the install mirror.
    discard

  build:
    setCurrentOwningPackageOverride("adwaitaFontsSource")
    try:
      # Appended once: the loop uses only shell builtins, and skips the
      # append when an earlier run of this step already added the line.
      let licensePatch =
        "found=; while IFS= read -r line; do case \"$line\" in " &
        "*\"'licenses', 'adwaita-fonts'\"*) found=1;; esac; " &
        "done < src/meson.build; [ -n \"$found\" ] || printf '%s\\n' " &
        "\"" & LicenseInstall & "\" >> src/meson.build"
      let pkg = meson_package(srcDir = "./src", configureOptions = @[],
        srcPatches = @[licensePatch])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
