## Source Serif 4 (4.005), installed from upstream's release archive.
##
## Adobe publishes the `4.005R` release's desktop fonts as one archive
## (`source-serif-4.005_Desktop.zip`): 60 static OpenType and 60 static
## TrueType files (the text family `Source Serif 4` and its optical sizes
## `Caption`, `SmText`, `Subhead` and `Display`, seven weights each, upright
## and italic) and the variable fonts in both flavours. Nothing is compiled:
## the recipe verifies the archive, unpacks it and places the files the way
## Nixpkgs does, `OTF/*.otf` under `usr/share/fonts/opentype/source-serif`,
## `TTF/*.ttf` under `usr/share/fonts/truetype/source-serif` and the variable
## `VAR/*.otf` under `usr/share/fonts/variable/source-serif`. The variable
## web fonts and the macOS `.DS_Store`/`__MACOSX` entries are left out. Font
## caches are left to the system's fontconfig.
##
## Digest: computed over bytes downloaded from the GitHub release asset;
## upstream publishes no checksum file. Each of the 124 font files in the
## archive is byte-identical to the file of the same path in the upstream
## `4.005R` tag.
## Not built.
##
## Prior art: Nixpkgs `pkgs/by-name/so/source-serif` takes the `4.005R` tag
## tree and installs exactly these three sets to the same three directories,
## with no override arguments; this recipe does the same from the release
## archive. Spack has no package for it.
##
## A zip archive is not something the fetch's `tar` can read, so the fetch
## keeps the file whole (`dataFile`) and the build unpacks it with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  SourceSerifVersion* = "4.005"
  SourceSerifUrl* =
    "https://github.com/adobe-fonts/source-serif/releases/download/4.005R/source-serif-4.005_Desktop.zip"
  SourceSerifSha256* =
    "549fdb8f9a682bd06944298621404969f6de77c2e422ff3b8244a1dcd6a0c425"
  SourceSerifOpentypeDir* = "usr/share/fonts/opentype/source-serif"
  SourceSerifTruetypeDir* = "usr/share/fonts/truetype/source-serif"
  SourceSerifVariableDir* = "usr/share/fonts/variable/source-serif"

func sourceSerifInstallCommand*(): string =
  ## The shell that unpacks the verified archive and places the fonts.
  ## ``$extracted/source`` is the archive the fetch kept whole.
  const root = "$out/unpacked/source-serif-4.005_Desktop"
  "rm -rf $out/unpacked $out/usr && " &
    "python3 -m zipfile -e $extracted/source $out/unpacked && " &
    "mkdir -p $out/" & SourceSerifOpentypeDir & " $out/" &
    SourceSerifTruetypeDir & " $out/" & SourceSerifVariableDir & " && " &
    "cp " & root & "/OTF/*.otf $out/" & SourceSerifOpentypeDir & "/ && " &
    "cp " & root & "/TTF/*.ttf $out/" & SourceSerifTruetypeDir & "/ && " &
    "cp " & root & "/VAR/*.otf $out/" & SourceSerifVariableDir & "/ && " &
    "rm -rf $out/unpacked"

package sourceSerifSource:
  versions:
    "4.005":
      sourceRevision = "4.005R"
      sourceUrl = SourceSerifUrl
      sourceRepository = "https://github.com/adobe-fonts/source-serif"

  fetch:
    url: SourceSerifUrl
    sha256: SourceSerifSha256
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

  files sourceSerifFonts:
    ## The installed font files, one path per line relative to the install
    ## root; the fonts themselves are published through the install tree.
    build:
      shell sourceSerifInstallCommand()
      shell "mkdir -p $out/share && cd $out && find usr -type f | LC_ALL=C sort > share/sourceSerifFonts && test -s share/sourceSerifFonts"

  runtimeDeps:
    discard
