## Carlito, a sans-serif face metric-compatible with Microsoft Calibri.
##
## Carlito has the same glyph widths as Calibri, so a document set in Calibri
## keeps its line and page breaks when Carlito stands in for it (LibreOffice
## documents from Windows, for example). The fontconfig snippet beside this
## recipe makes the substitution: `fc-match Calibri` answers Carlito.
## Stock fontconfig 2.18.3 already maps Calibri to Carlito in its own
## `30-metric-aliases.conf`; the snippet keeps the substitution with an
## older fontconfig and with a configuration that leaves that file out.
##
## The build reads `30-calibri.conf` from the recipe directory, outside the
## declared source tree, so editing it alone may not invalidate a cached
## build.
##
## Upstream (https://github.com/googlefonts/carlito) publishes no release
## archives and no tags. Its repository carried the built TTFs until late
## 2026; the newest of them are Carlito 1.104 at commit 3a810ca (2023-03-09).
## The fetch pins Debian's unmodified orig tarball of that commit, which is
## the only archive of those fonts. Its SHA-256 is the one Debian publishes in
## `fonts-crosextra-carlito_20230309-2.dsc`; the bytes downloaded when this
## recipe was written match it. snapshot.debian.org keeps the same file if
## the Debian pool drops it.
##
## Prior art: nixpkgs `pkgs/by-name/ca/carlito` still ships the 2013 Chrome OS
## tarball (Carlito 1.103), copies `*.ttf` to `share/fonts/truetype` and
## installs the same Calibri alias as `etc/fonts/conf.d/30-calibri.conf`; it
## has no options. Spack has no package. Fedora additionally ships a snippet
## that prefers Carlito for every `sans-serif` request; this recipe does not,
## so installing it does not change the default sans-serif face.
##
## Verification: built in the cloud sandbox (V2).

import repro_project_dsl

const
  CarlitoVersion* = "20230309"
  CarlitoUpstreamCommit* = "3a810cab78ebd6e2e4eed42af9e8453c4f9b850a"
  CarlitoSourceUrl* =
    "https://deb.debian.org/debian/pool/main/f/fonts-crosextra-carlito/" &
      "fonts-crosextra-carlito_20230309.orig.tar.gz"
  CarlitoSourceHash* =
    "72f4f92c4e71c82ba261230ae7aa2e7a3f5fa85a3e8e820288d7eeb1ae55f6dc"
  CarlitoSourceRepository* = "https://github.com/googlefonts/carlito"
  CarlitoFontDir* = "share/fonts/truetype/carlito"
  CarlitoFontconfigSnippet* = "30-calibri.conf"
  CarlitoFaces* = [
    "Carlito-Regular.ttf",
    "Carlito-Bold.ttf",
    "Carlito-Italic.ttf",
    "Carlito-BoldItalic.ttf",
  ]
  CarlitoNativeBuildDeps* = ["mkdir", "cp", "ln", "rm"]

const
  CarlitoArtifact* = "carlitoFonts"
  CarlitoFaceManifest* = block:
    ## Lists the installed faces, relative to `$out`, in `$out/<artifact>`:
    ## the regular file the standard provider's stage-copy publishes as
    ## the artifact, since the fonts themselves are a directory tree. It
    ## sits outside `$out/share`, so the install mirror leaves it out.
    var command = "printf '%s\\n'"
    for face in CarlitoFaces:
      command.add " " & CarlitoFontDir & "/" & face
    command & " > $out/" & CarlitoArtifact

package carlitoSource:
  versions:
    "20230309":
      sourceRevision = CarlitoUpstreamCommit
      sourceUrl = CarlitoSourceUrl
      sourceRepository = CarlitoSourceRepository

  fetch:
    url: CarlitoSourceUrl
    sha256: CarlitoSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "mkdir"
    "cp"
    "ln"
    "rm"

  buildDeps:
    discard

  config:
    discard

  files carlitoFonts:
    ## The four Carlito TTFs under `share/fonts/truetype/carlito`, the
    ## Calibri alias under `share/fontconfig/conf.avail` (enabled from
    ## `etc/fonts/conf.d`) and the OFL text.
    build:
      shell "mkdir -p $out/share/fonts/truetype/carlito $out/share/fontconfig/conf.avail $out/share/licenses/carlito"
      shell "cp fonts/ttf/Carlito-Regular.ttf fonts/ttf/Carlito-Bold.ttf fonts/ttf/Carlito-Italic.ttf fonts/ttf/Carlito-BoldItalic.ttf $out/share/fonts/truetype/carlito/"
      shell "cp $extracted/../30-calibri.conf $out/share/fontconfig/conf.avail/30-calibri.conf"
      shell "cp OFL.txt $out/share/licenses/carlito/OFL.txt"
      # The install mirror: `usr/` from `$out`, and the alias enabled in
      # `etc/fonts/conf.d` the way distributions do, as a link into
      # `conf.avail`.
      shell "rm -rf ${OUT_MIRROR}/usr ${OUT_MIRROR}/etc && mkdir -p ${OUT_MIRROR}/usr ${OUT_MIRROR}/etc/fonts/conf.d && cp -a $out/share ${OUT_MIRROR}/usr/ && ln -s ../../../usr/share/fontconfig/conf.avail/30-calibri.conf ${OUT_MIRROR}/etc/fonts/conf.d/30-calibri.conf"
      shell CarlitoFaceManifest

  runtimeDeps:
    discard
