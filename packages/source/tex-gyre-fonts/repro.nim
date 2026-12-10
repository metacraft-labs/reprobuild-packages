## TeX Gyre, the GUST e-foundry's extended text faces.
##
## Adventor, Bonum, Chorus, Cursor, Heros (and Heros Condensed), Pagella,
## Schola and Termes: revivals of the URW base-35 families (Avant Garde,
## Bookman, Zapf Chancery, Courier, Helvetica, Palatino, Century Schoolbook,
## Times) with wide Latin coverage, as OpenType for Typst, XeLaTeX, LuaLaTeX
## and every fontconfig application.
##
## Upstream (https://www.gust.org.pl/projects/e-foundry/tex-gyre) publishes
## each release as a zip of the OTFs. The fetch pins 2.609 of 31 March 2026,
## the latest (CTAN still carries 2.501). GUST publishes no checksum; the
## SHA-256 here was computed from the bytes downloaded when this recipe was
## written, whose BLAKE2b digest matches the one Arch Linux's
## `tex-gyre-fonts` 2.609 PKGBUILD records for the same archive.
##
## The fetch engine extracts tar archives only, so the zip is fetched as a
## single verified file and `unzip` unpacks its OTFs. The zip carries no
## license; `GUST-FONT-LICENSE.txt` beside this recipe is the text GUST
## publishes at https://www.gust.org.pl/fonts/licenses/GUST-FONT-LICENSE.txt
## (SHA-256 5eb61bb8...e4433, also matching Arch's recorded digest).
##
## The build reads `GUST-FONT-LICENSE.txt` from the recipe directory, outside
## the declared source tree, so editing it alone may not invalidate a cached
## build.
##
## Prior art: nixpkgs `pkgs/by-name/gy/gyre-fonts` installs the 2.501 zip's
## `*.otf` under `share/fonts/opentype`; its newer `tex-gyre.<family>` set
## fetches 2.609 per family. Neither has options. Spack has no package.
##
## Verification: not built.

import repro_project_dsl

const
  TexGyreVersion* = "2.609"
  TexGyreSourceUrl* =
    "https://www.gust.org.pl/projects/e-foundry/tex-gyre/whole/" &
      "tex_gyre-otf-2_609-31_03_2026.zip"
  TexGyreSourceHash* =
    "1731555aea263ad82e7f555fb6483ec98342593d63822f658f7a9f8023d85a33"
  TexGyreSourceRepository* =
    "https://www.gust.org.pl/projects/e-foundry/tex-gyre"
  TexGyreFontDir* = "share/fonts/opentype/tex-gyre"
  TexGyreLicense* = "GUST-FONT-LICENSE.txt"
  TexGyreFamilies* = [
    "adventor", "bonum", "chorus", "cursor", "heros", "heroscn", "pagella",
    "schola", "termes",
  ]
  TexGyreFaceCount* = 33
  TexGyreNativeBuildDeps* = ["mkdir", "cp", "rm", "unzip"]

package texGyreFontsSource:
  versions:
    "2.609":
      sourceRevision = "2.609"
      sourceUrl = TexGyreSourceUrl
      sourceRepository = TexGyreSourceRepository

  fetch:
    url: TexGyreSourceUrl
    sha256: TexGyreSourceHash
    dataFile: true

  nativeBuildDeps:
    "mkdir"
    "cp"
    "rm"
    "unzip"

  buildDeps:
    discard

  config:
    discard

  files fonts:
    ## The 33 TeX Gyre OTFs under `share/fonts/opentype/tex-gyre` and the
    ## GUST Font License text.
    build:
      shell "mkdir -p $out/share/fonts/opentype/tex-gyre $out/share/licenses/tex-gyre-fonts"
      # The fetched zip is `$extracted/source`. It has no top directory;
      # `-j` keeps the OTFs flat even if a later release adds one.
      shell "unzip -q -o -j $extracted/source '*.otf' -d $out/share/fonts/opentype/tex-gyre"
      shell "cp $extracted/../GUST-FONT-LICENSE.txt $out/share/licenses/tex-gyre-fonts/GUST-FONT-LICENSE.txt"
      shell "rm -rf ${OUT_MIRROR}/usr && mkdir -p ${OUT_MIRROR}/usr && cp -a $out/share ${OUT_MIRROR}/usr/"

  runtimeDeps:
    discard
