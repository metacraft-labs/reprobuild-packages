## Font Awesome Free 7.3.1 desktop fonts, installed from the upstream release.
##
## Font Awesome is the icon font that status bars such as waybar reference by
## code point. This recipe installs the three desktop OpenType fonts (Brands,
## Free Regular, Free Solid) from upstream's `fontawesome-free-7.3.1-desktop.zip`
## release asset. Nothing is compiled.
##
## Digest: computed from bytes downloaded from the release asset URL below.
## Upstream publishes no checksum for the zip (the npm integrity value covers
## the web package, which carries no OTF files).
##
## Verification: built in the cloud sandbox (V2): `repro build` with
## `--tool-provisioning=path`, then `fc-query` on every installed font file.
##
## Prior art. Nixpkgs (`pkgs/data/fonts/font-awesome/default.nix`) fetches the
## git tag and installs `otfs/*.otf` into `share/fonts/opentype`; it keeps one
## attribute per major version (`font-awesome_4` .. `font-awesome_7`) because
## v5 and v6 renamed icons. This recipe pins the current major only. The fonts
## go into a package directory (`share/fonts/opentype/font-awesome`) so they
## cannot collide with another package's files in a merged profile; fontconfig
## scans `share/fonts` recursively, so they are found without a conf file
## (upstream ships none). The OFL license text is installed beside them.
## Spack has no package for the font.
##
## A release zip is not a tarball, so the fetch keeps the file whole
## (`dataFile`) and the build unpacks the needed members with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  FontAwesomeUrl =
    "https://github.com/FortAwesome/Font-Awesome/releases/download/7.3.1/fontawesome-free-7.3.1-desktop.zip"

package fontAwesomeSource:
  versions:
    "7.3.1":
      sourceRevision = "7.3.1"
      sourceUrl = FontAwesomeUrl
      sourceRepository = "https://github.com/FortAwesome/Font-Awesome"

  fetch:
    url: FontAwesomeUrl
    sha256: "c61edde261707f33376a28e9a30bb8c70c1a20bf0bd975206b809f3b3b70add5"
    dataFile: true

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "cp"
    ## Unpacks the release zip.
    "python3 >=3.10"

  buildDeps:
    discard

  config:
    discard

  files fonts:
    ## `share/fonts/opentype/font-awesome/*.otf`, found by fontconfig's
    ## recursive scan of `share/fonts`.
    build:
      shell "rm -rf $extracted/unpacked && mkdir -p $extracted/unpacked $out/share/fonts/opentype/font-awesome $out/share/licenses/font-awesome"
      shell "python3 -m zipfile -e $extracted/source $extracted/unpacked"
      shell "cp $extracted/unpacked/fontawesome-free-7.3.1-desktop/otfs/*.otf $out/share/fonts/opentype/font-awesome/"
      shell "cp $extracted/unpacked/fontawesome-free-7.3.1-desktop/LICENSE.txt $out/share/licenses/font-awesome/LICENSE.txt"
      shell "test -f \"$out/share/fonts/opentype/font-awesome/Font Awesome 7 Free-Solid-900.otf\" && test -f \"$out/share/fonts/opentype/font-awesome/Font Awesome 7 Free-Regular-400.otf\" && test -f \"$out/share/fonts/opentype/font-awesome/Font Awesome 7 Brands-Regular-400.otf\""

  runtimeDeps:
    discard
