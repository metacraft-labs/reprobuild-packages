## Inter 4.1 fonts, installed from the upstream release.
##
## Inter is a UI typeface; GNOME's Adwaita Sans is derived from it, and many
## desktop themes and web-style applications name it directly. This recipe
## installs what upstream's `help.txt` recommends for desktop use: the
## `Inter.ttc` collection (the static "Inter" and "Inter Display" families)
## and the two variable fonts `InterVariable.ttf` and
## `InterVariable-Italic.ttf`, from the `Inter-4.1.zip` release asset. Nothing
## is compiled.
##
## Digest: computed from bytes downloaded from the release asset URL below;
## upstream publishes no checksum file. The same SHA-256 is the one GNOME's
## adwaita-fonts 51.0 pins for this archive in `sans/update-fonts.sh`.
##
## Verification: built in the cloud sandbox (V2): `repro build` with
## `--tool-provisioning=path`, then `fc-list`, `fc-match` and `fc-scan` against a
## `fonts.conf` whose only `<dir>` is the install mirror's `usr/share/fonts`.
##
## Prior art. Nixpkgs (`pkgs/by-name/in/inter/package.nix`) unpacks the same
## zip, drops `extras/` and the web fonts, and installs the `.ttc` and `.ttf`
## files into `share/fonts/truetype`; it has no override options. This recipe
## installs the same three files, in a package directory
## (`share/fonts/truetype/inter`) so they cannot collide with another
## package's files in a merged profile, plus the OFL license text.
## The build writes under `$out/share`; reprobuild's install mirror for shell
## recipes publishes that tree as `.repro/output/install/usr/share`, so the
## fonts land in `usr/share/fonts`, the directory the catalog's fontconfig
## (prefix `/usr`) scans recursively. fontconfig finds them there with no
## conf file (checked with `fc-list` and `fc-match` against a `fonts.conf`
## that names only the mirror's `usr/share/fonts`); upstream ships none.
## Spack has no package for Inter.
##
## A release zip is not a tarball, so the fetch keeps the file whole
## (`dataFile`) and the build unpacks the needed members with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  InterUrl = "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip"

package interFontSource:
  versions:
    "4.1":
      sourceRevision = "v4.1"
      sourceUrl = InterUrl
      sourceRepository = "https://github.com/rsms/inter"

  fetch:
    url: InterUrl
    sha256: "9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e"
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
    ## `usr/share/fonts/truetype/inter/{Inter.ttc,InterVariable.ttf,
    ## InterVariable-Italic.ttf}` in the install mirror.
    build:
      shell "rm -rf $extracted/unpacked && mkdir -p $extracted/unpacked $out/share/fonts/truetype/inter $out/share/licenses/inter-font"
      shell "python3 -c \"import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2], sys.argv[3:])\" $extracted/source $extracted/unpacked Inter.ttc InterVariable.ttf InterVariable-Italic.ttf LICENSE.txt"
      shell "cp $extracted/unpacked/Inter.ttc $extracted/unpacked/InterVariable.ttf $extracted/unpacked/InterVariable-Italic.ttf $out/share/fonts/truetype/inter/"
      shell "cp $extracted/unpacked/LICENSE.txt $out/share/licenses/inter-font/LICENSE.txt"
      shell "test -s $out/share/fonts/truetype/inter/Inter.ttc && test -s $out/share/fonts/truetype/inter/InterVariable.ttf && test -s $out/share/fonts/truetype/inter/InterVariable-Italic.ttf"

  runtimeDeps:
    discard
