## Noto Sans CJK 2.004 (Chinese, Japanese and Korean), installed from the upstream
## release.
##
## Without a CJK font, Chinese, Japanese and Korean text renders as boxes.
## This recipe installs the variable OpenType collections `NotoSansCJK-VF.otf.ttc`, `NotoSansMonoCJK-VF.otf.ttc`
## ("Noto Sans CJK {JP,KR,SC,TC,HK}" and "Noto Sans Mono CJK {JP,KR,SC,TC,HK}", every weight on a variable axis) from upstream's
## `01_NotoSansCJK-OTF-VF.zip` release asset (259 MB). Nothing is compiled.
##
## Digest: computed from bytes downloaded from the release asset URL below;
## upstream publishes no checksum file for its release zips. Each installed
## font was also checked against the blob of the same path in the
## `Sans2.004` tag and against the per-file SHA-256 in upstream's SPDX
## manifest.
##
## Verification: built in the cloud sandbox (V2): `repro build` with
## `--tool-provisioning=path`, then `fc-list`, `fc-match` and `fc-scan` against a
## `fonts.conf` whose only `<dir>` is the install mirror's `usr/share/fonts`.
##
## Prior art. Nixpkgs (`pkgs/by-name/no/noto-fonts-cjk-sans/package.nix`) fetches the `Sans2.004` tag and,
## by default (`static ? false`), installs `Sans/Variable/OTC/*.otf.ttc`
## into `share/fonts/opentype/noto-cjk`; with `static = true` it installs the
## per-weight static collections instead. This recipe follows the default:
## the same files, byte for byte, into the same directory, plus the OFL
## license text. It does not offer the static variant: that is a different
## release archive (`03_NotoSansCJK-OTC.zip`), and a recipe pins one.
## The build writes under `$out/share`; reprobuild's install mirror for shell
## recipes publishes that tree as `.repro/output/install/usr/share`, so the
## fonts land in `usr/share/fonts`, the directory the catalog's fontconfig
## (prefix `/usr`) scans recursively. fontconfig finds them there with no
## conf file (checked with `fc-list` and `fc-match` against a `fonts.conf`
## that names only the mirror's `usr/share/fonts`); upstream ships none.
## fontconfig matches a CJK request (`sans:lang=ja`, ...) to these faces by
## their language coverage. Nixpkgs ships no conf file either. Spack has no package for Noto CJK.
##
## A release zip is not a tarball, so the fetch keeps the file whole
## (`dataFile`) and the build extracts only the needed members with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  NotoCjkUrl =
    "https://github.com/notofonts/noto-cjk/releases/download/Sans2.004/01_NotoSansCJK-OTF-VF.zip"

package notoFontsCjkSansSource:
  versions:
    "2.004":
      sourceRevision = "Sans2.004"
      sourceUrl = NotoCjkUrl
      sourceRepository = "https://github.com/notofonts/noto-cjk"

  fetch:
    url: NotoCjkUrl
    sha256: "d5e33aebad9f8a0c0896a4a29199ef85ca966134db164426c74e83e6f13c43cd"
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
    ## `usr/share/fonts/opentype/noto-cjk/*.otf.ttc` in the install mirror.
    build:
      shell "rm -rf $extracted/unpacked && mkdir -p $extracted/unpacked $out/share/fonts/opentype/noto-cjk $out/share/licenses/noto-fonts-cjk-sans"
      shell "python3 -c \"import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2], sys.argv[3:])\" $extracted/source $extracted/unpacked Variable/OTC/NotoSansCJK-VF.otf.ttc Variable/OTC/NotoSansMonoCJK-VF.otf.ttc LICENSE"
      shell "cp $extracted/unpacked/Variable/OTC/NotoSansCJK-VF.otf.ttc $extracted/unpacked/Variable/OTC/NotoSansMonoCJK-VF.otf.ttc $out/share/fonts/opentype/noto-cjk/"
      shell "cp $extracted/unpacked/LICENSE $out/share/licenses/noto-fonts-cjk-sans/LICENSE"
      shell "test -s $out/share/fonts/opentype/noto-cjk/NotoSansCJK-VF.otf.ttc && test -s $out/share/fonts/opentype/noto-cjk/NotoSansMonoCJK-VF.otf.ttc"

  runtimeDeps:
    discard
