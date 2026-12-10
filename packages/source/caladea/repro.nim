## Caladea, a serif face metric-compatible with Microsoft Cambria.
##
## Caladea has the same glyph widths as Cambria, so a document set in Cambria
## keeps its line and page breaks when Caladea stands in for it. The
## fontconfig snippet beside this recipe makes the substitution:
## `fc-match Cambria` answers Caladea. Stock fontconfig 2.18.3 already maps
## Cambria to Caladea in its own `30-metric-aliases.conf`; the snippet keeps
## the substitution with an older fontconfig and with a configuration that
## leaves that file out.
##
## The build reads `30-cambria.conf` from the recipe directory, outside the
## declared source tree, so editing it alone may not invalidate a cached
## build.
##
## Upstream (https://github.com/huertatipografica/Caladea, mirrored as
## googlefonts/caladea) publishes no release archives and no tags. Its
## newest built fonts are Caladea 1.001 under the OFL, at commit 336a529
## (2020-02-11). The fetch pins Debian's unmodified orig tarball of that
## commit, which is the only archive of those fonts. Its SHA-256 is the one
## Debian publishes in `fonts-crosextra-caladea_20200211-2.dsc`; the bytes
## downloaded when this recipe was written match it. snapshot.debian.org
## keeps the same file if the Debian pool drops it.
##
## Prior art: nixpkgs `pkgs/by-name/ca/caladea` still ships the 2013 Chrome OS
## tarball (Caladea 1.002 under Apache-2.0, which carries no license file),
## copies `*.ttf` to `share/fonts/truetype` and installs the same Cambria
## alias as `etc/fonts/conf.d/30-cambria.conf`; it has no options. Spack has
## no package. Like nixpkgs and Debian, the recipe installs the TTFs only (the
## archive also carries OTFs and a QA report under `fonts/ttf/qaCaladea6`).
## Fedora additionally ships a snippet that prefers Caladea for every `serif`
## request; this recipe does not, so it leaves the default serif face alone.
##
## Verification: built in the cloud sandbox (V2).

import repro_project_dsl

const
  CaladeaVersion* = "20200211"
  CaladeaUpstreamCommit* = "336a529cfad3d103d6527752686f8331d13e820a"
  CaladeaSourceUrl* =
    "https://deb.debian.org/debian/pool/main/f/fonts-crosextra-caladea/" &
      "fonts-crosextra-caladea_20200211.orig.tar.gz"
  CaladeaSourceHash* =
    "2737242dbeb1e7fc728a9e3ef5509af3513666a826f4d40205c2e5ce3a7768ea"
  CaladeaSourceRepository* = "https://github.com/huertatipografica/Caladea"
  CaladeaFontDir* = "share/fonts/truetype/caladea"
  CaladeaFontconfigSnippet* = "30-cambria.conf"
  CaladeaFaces* = [
    "Caladea-Regular.ttf",
    "Caladea-Bold.ttf",
    "Caladea-Italic.ttf",
    "Caladea-BoldItalic.ttf",
  ]
  CaladeaNativeBuildDeps* = ["mkdir", "cp", "ln", "rm"]

const
  CaladeaArtifact* = "caladeaFonts"
  CaladeaFaceManifest* = block:
    ## Lists the installed faces, relative to `$out`, in `$out/<artifact>`:
    ## the regular file the standard provider's stage-copy publishes as
    ## the artifact, since the fonts themselves are a directory tree. It
    ## sits outside `$out/share`, so the install mirror leaves it out.
    var command = "printf '%s\\n'"
    for face in CaladeaFaces:
      command.add " " & CaladeaFontDir & "/" & face
    command & " > $out/" & CaladeaArtifact

package caladeaSource:
  versions:
    "20200211":
      sourceRevision = CaladeaUpstreamCommit
      sourceUrl = CaladeaSourceUrl
      sourceRepository = CaladeaSourceRepository

  fetch:
    url: CaladeaSourceUrl
    sha256: CaladeaSourceHash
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

  files caladeaFonts:
    ## The four Caladea TTFs under `share/fonts/truetype/caladea`, the
    ## Cambria alias under `share/fontconfig/conf.avail` (enabled from
    ## `etc/fonts/conf.d`) and the OFL text.
    build:
      shell "mkdir -p $out/share/fonts/truetype/caladea $out/share/fontconfig/conf.avail $out/share/licenses/caladea"
      shell "cp fonts/ttf/Caladea-Regular.ttf fonts/ttf/Caladea-Bold.ttf fonts/ttf/Caladea-Italic.ttf fonts/ttf/Caladea-BoldItalic.ttf $out/share/fonts/truetype/caladea/"
      shell "cp $extracted/../30-cambria.conf $out/share/fontconfig/conf.avail/30-cambria.conf"
      shell "cp OFL.txt $out/share/licenses/caladea/OFL.txt"
      # The install mirror: `usr/` from `$out`, and the alias enabled in
      # `etc/fonts/conf.d` the way distributions do, as a link into
      # `conf.avail`.
      shell "rm -rf ${OUT_MIRROR}/usr ${OUT_MIRROR}/etc && mkdir -p ${OUT_MIRROR}/usr ${OUT_MIRROR}/etc/fonts/conf.d && cp -a $out/share ${OUT_MIRROR}/usr/ && ln -s ../../../usr/share/fontconfig/conf.avail/30-cambria.conf ${OUT_MIRROR}/etc/fonts/conf.d/30-cambria.conf"
      shell CaladeaFaceManifest

  runtimeDeps:
    discard
