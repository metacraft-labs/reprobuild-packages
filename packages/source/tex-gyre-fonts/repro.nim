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
## Verification: built in the cloud sandbox (V2).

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
  ## The 33 OTFs at the top of the zip: four styles of each family, except
  ## Chorus, which has its medium italic only.
  TexGyreFaces* = [
    "texgyreadventor-bold.otf",
    "texgyreadventor-bolditalic.otf",
    "texgyreadventor-italic.otf",
    "texgyreadventor-regular.otf",
    "texgyrebonum-bold.otf",
    "texgyrebonum-bolditalic.otf",
    "texgyrebonum-italic.otf",
    "texgyrebonum-regular.otf",
    "texgyrechorus-mediumitalic.otf",
    "texgyrecursor-bold.otf",
    "texgyrecursor-bolditalic.otf",
    "texgyrecursor-italic.otf",
    "texgyrecursor-regular.otf",
    "texgyreheros-bold.otf",
    "texgyreheros-bolditalic.otf",
    "texgyreheros-italic.otf",
    "texgyreheros-regular.otf",
    "texgyreheroscn-bold.otf",
    "texgyreheroscn-bolditalic.otf",
    "texgyreheroscn-italic.otf",
    "texgyreheroscn-regular.otf",
    "texgyrepagella-bold.otf",
    "texgyrepagella-bolditalic.otf",
    "texgyrepagella-italic.otf",
    "texgyrepagella-regular.otf",
    "texgyreschola-bold.otf",
    "texgyreschola-bolditalic.otf",
    "texgyreschola-italic.otf",
    "texgyreschola-regular.otf",
    "texgyretermes-bold.otf",
    "texgyretermes-bolditalic.otf",
    "texgyretermes-italic.otf",
    "texgyretermes-regular.otf",
  ]
  TexGyreNativeBuildDeps* = ["mkdir", "cp", "rm", "unzip"]

const TexGyreUnzipFaces* = block:
  ## Extracts every face in `TexGyreFaces` by name from the fetched zip
  ## (`$extracted/source`); `unzip` fails when a named member is missing,
  ## so an archive that lacks one fails the build.
  var command = "unzip -q -o $extracted/source"
  for face in TexGyreFaces:
    command.add " " & face
  command & " -d $out/" & TexGyreFontDir

const
  TexGyreArtifact* = "texGyreFonts"
  TexGyreFaceManifest* = block:
    ## Lists the installed faces, relative to `$out`, in `$out/<artifact>`:
    ## the regular file the standard provider's stage-copy publishes as
    ## the artifact, since the fonts themselves are a directory tree. It
    ## sits outside `$out/share`, so the install mirror leaves it out.
    var command = "printf '%s\\n'"
    for face in TexGyreFaces:
      command.add " " & TexGyreFontDir & "/" & face
    command & " > $out/" & TexGyreArtifact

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

  files texGyreFonts:
    ## The 33 TeX Gyre OTFs under `share/fonts/opentype/tex-gyre` and the
    ## GUST Font License text.
    build:
      shell "mkdir -p $out/share/fonts/opentype/tex-gyre $out/share/licenses/tex-gyre-fonts"
      shell TexGyreUnzipFaces
      shell "cp $extracted/../GUST-FONT-LICENSE.txt $out/share/licenses/tex-gyre-fonts/GUST-FONT-LICENSE.txt"
      shell "rm -rf ${OUT_MIRROR}/usr && mkdir -p ${OUT_MIRROR}/usr && cp -a $out/share ${OUT_MIRROR}/usr/"
      shell TexGyreFaceManifest

  runtimeDeps:
    discard
