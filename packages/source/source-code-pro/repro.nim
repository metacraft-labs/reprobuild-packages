## Source Code Pro 2.042 (italics 1.062), installed from upstream's release
## archive.
##
## Adobe publishes the release (tag `2.042R-u/1.062R-i/1.026R-vf`) as separate
## OpenType and TrueType archives; this recipe takes the OpenType one
## (`OTF-source-code-pro-2.042R-u_1.062R-i.zip`): 14 static CFF-flavoured
## OpenType files, seven weights from ExtraLight to Black, upright and italic,
## all the `Source Code Pro` family. Nothing is compiled: the recipe verifies
## the archive, unpacks it and places the files under
## `usr/share/fonts/opentype/source-code-pro`. Font caches are left to the
## system's fontconfig. The release publishes no variable-font archive.
##
## Digest: computed over bytes downloaded from the GitHub release asset;
## upstream publishes no checksum file. The unpacked archive reproduces the
## content hash Nixpkgs pins for the same asset
## (`sha256-+BnfmD+AjObSoVxPvFAqbnMD2j5qf2YmbXGQtXoaiy0=`).
## Not built.
##
## Prior art: Nixpkgs `pkgs/by-name/so/source-code-pro` fetches the same
## OpenType asset and installs it under `share/fonts/opentype`, with no
## override arguments; this recipe does the same. Spack has no package for it.
##
## A zip archive is not something the fetch's `tar` can read, so the fetch
## keeps the file whole (`dataFile`) and the build unpacks it with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  SourceCodeProVersion* = "2.042"
  SourceCodeProUrl* =
    "https://github.com/adobe-fonts/source-code-pro/releases/download/2.042R-u%2F1.062R-i%2F1.026R-vf/OTF-source-code-pro-2.042R-u_1.062R-i.zip"
  SourceCodeProSha256* =
    "754a2e3ebb945ae905d720ac5896b3b34acc9546dd6551ef9536869788629dae"
  SourceCodeProFontDir* = "usr/share/fonts/opentype/source-code-pro"

func sourceCodeProInstallCommand*(): string =
  ## The shell that unpacks the verified archive and places the fonts.
  ## ``$extracted/source`` is the archive the fetch kept whole.
  "rm -rf $out/unpacked $out/usr && " &
    "python3 -m zipfile -e $extracted/source $out/unpacked && " &
    "mkdir -p $out/" & SourceCodeProFontDir & " && " &
    "cp $out/unpacked/OTF/*.otf $out/" & SourceCodeProFontDir &
    "/ && rm -rf $out/unpacked"

package sourceCodeProSource:
  versions:
    "2.042":
      sourceRevision = "2.042R-u/1.062R-i/1.026R-vf"
      sourceUrl = SourceCodeProUrl
      sourceRepository = "https://github.com/adobe-fonts/source-code-pro"

  fetch:
    url: SourceCodeProUrl
    sha256: SourceCodeProSha256
    dataFile: true

  nativeBuildDeps:
    "sh"
    "python3 >=3.10"
    "mkdir"
    "rm"
    "cp"
    "find"
    "sort"

  buildDeps:
    discard

  config:
    discard

  files sourceCodeProFonts:
    ## The installed font files, one path per line relative to the install
    ## root; the fonts themselves are published through the install tree.
    build:
      shell sourceCodeProInstallCommand()
      shell "mkdir -p $out/share && cd $out && find usr -type f | LC_ALL=C sort > share/sourceCodeProFonts && test -s share/sourceCodeProFonts"

  runtimeDeps:
    discard
