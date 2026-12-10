## Libertinus, a text-face family descended from Linux Libertine and Biolinum.
##
## Serif (six weights and styles, plus Display and Initials), Sans, Mono,
## Keyboard and an OpenType MATH face, which is what Typst, XeLaTeX and
## LuaLaTeX need for book-quality text and mathematics.
##
## Upstream (https://github.com/alerque/libertinus) publishes each release as
## an archive of the built fonts. The fetch pins 7.051, the latest. Its
## SHA-256 is the one Arch Linux's `libertinus-font` PKGBUILD (maintained by
## the upstream author) and nixpkgs both record for this archive; the bytes
## downloaded when this recipe was written match it. Upstream also publishes a
## `.zip` with the same contents, for which no digest is published.
##
## Prior art: nixpkgs `pkgs/by-name/li/libertinus` fetches the same archive
## and installs every OTF under `share/fonts/opentype` and every TTF under
## `share/fonts/truetype` (its WOFF2 files go to a separate `webfont` output);
## it has no options. Arch splits OTF and TTF into two packages. Spack has no
## package. Like nixpkgs, this recipe installs both formats.
##
## Verification: built in the cloud sandbox (V2).

import repro_project_dsl

const
  LibertinusVersion* = "7.051"
  LibertinusSourceUrl* =
    "https://github.com/alerque/libertinus/releases/download/v7.051/" &
      "Libertinus-7.051.tar.zst"
  LibertinusSourceHash* =
    "250677c929d3775a30913643594379af264ac2ef2801035aa1dcbe30b9be23a6"
  LibertinusSourceRepository* = "https://github.com/alerque/libertinus"
  LibertinusOpentypeDir* = "share/fonts/opentype/libertinus"
  LibertinusTruetypeDir* = "share/fonts/truetype/libertinus"
  LibertinusFaces* = [
    "LibertinusSerif-Regular",
    "LibertinusSerif-Italic",
    "LibertinusSerif-Semibold",
    "LibertinusSerif-SemiboldItalic",
    "LibertinusSerif-Bold",
    "LibertinusSerif-BoldItalic",
    "LibertinusSerifDisplay-Regular",
    "LibertinusSerifInitials-Regular",
    "LibertinusSans-Regular",
    "LibertinusSans-Italic",
    "LibertinusSans-Bold",
    "LibertinusMono-Regular",
    "LibertinusMath-Regular",
    "LibertinusKeyboard-Regular",
  ]
  LibertinusNativeBuildDeps* = ["mkdir", "cp", "rm"]

package libertinusSource:
  versions:
    "7.051":
      sourceRevision = "v7.051"
      sourceUrl = LibertinusSourceUrl
      sourceRepository = LibertinusSourceRepository

  fetch:
    url: LibertinusSourceUrl
    sha256: LibertinusSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "mkdir"
    "cp"
    "rm"

  buildDeps:
    discard

  config:
    discard

  files fonts:
    ## The fourteen faces as OTF under `share/fonts/opentype/libertinus` and
    ## as TTF under `share/fonts/truetype/libertinus`, and the OFL text.
    build:
      shell "mkdir -p $out/share/fonts/opentype/libertinus $out/share/fonts/truetype/libertinus $out/share/licenses/libertinus"
      shell "cp static/OTF/*.otf $out/share/fonts/opentype/libertinus/"
      shell "cp static/TTF/*.ttf $out/share/fonts/truetype/libertinus/"
      shell "cp OFL.txt $out/share/licenses/libertinus/OFL.txt"
      shell "rm -rf ${OUT_MIRROR}/usr && mkdir -p ${OUT_MIRROR}/usr && cp -a $out/share ${OUT_MIRROR}/usr/"

  runtimeDeps:
    discard
