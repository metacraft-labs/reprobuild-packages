## Source Serif 4, version 4.005, installed from upstream's release archive.
##
## Installs the font families "Source Serif 4" and its optical sizes "Source
## Serif 4 Caption", "SmText", "Subhead" and "Display", plus "Source Serif 4
## Variable" under ``usr/share/fonts``, where fontconfig finds them; the font
## caches are left to the system. Nothing is compiled: upstream builds these
## fonts from their sources and publishes them as a release asset, and this
## recipe installs that asset's files.
##
## Source: https://github.com/adobe-fonts/source-serif/releases/download/4.005R/source-serif-4.005_Desktop.zip
## (tag ``4.005R`` of https://github.com/adobe-fonts/source-serif).
## Digest: upstream publishes no checksums for its release assets, so the
## SHA-256 below was computed over the 17,634,695 bytes downloaded from that URL
## on 2026-12-10.
## Verification: built in the cloud sandbox (V2).
##
## The archive is a zip, which the fetch step does not unpack, so it is fetched
## whole (``dataFile``) and the build unpacks it with Python's ``zipfile``
## module, as ``packages/source/python-msgspec`` does with its wheel.
##
## Prior art: Nixpkgs ``pkgs/by-name/so/source-serif/package.nix``
## (NixOS/nixpkgs@61edfbc1). Nixpkgs fetches the repository archive of the
## `4.005R` tag and installs `OTF/*.otf`, `TTF/*.ttf` and `VAR/*.otf` into
## `share/fonts/{opentype,truetype,variable}`. This recipe installs the same
## three sets into the same three directories, from upstream's `Desktop`
## release asset, which holds those directories. Spack
## (spack/spack-packages@852af935) has no package for this font.

import repro_project_dsl

const
  SourceSerifVersion* = "4.005"
  SourceSerifArchiveUrl* =
    "https://github.com/adobe-fonts/source-serif/releases/download/4.005R/source-serif-4.005_Desktop.zip"
  SourceSerifArchiveSha256* =
    "549fdb8f9a682bd06944298621404969f6de77c2e422ff3b8244a1dcd6a0c425"
  SourceSerifOpentypeDir* = "usr/share/fonts/opentype/source-serif"
  SourceSerifTruetypeDir* = "usr/share/fonts/truetype/source-serif"
  SourceSerifVariableDir* = "usr/share/fonts/variable/source-serif"
  SourceSerifLicenseDir* = "usr/share/licenses/source-serif"
  SourceSerifManifest* = "share/sourceSerifFonts"

func sourceSerifInstallCommand*(): string =
  ## The one shell action of the build, run in the directory that holds the
  ## fetched archive as ``source``: unpack it with Python's ``zipfile``,
  ## copy the font files into their ``usr/share/fonts`` directories under
  ## ``$out`` (the engine mirrors ``$out/usr`` into the install tree), and
  ## list what was installed in ``$out/share/sourceSerifFonts``, the file the
  ## ``files`` artifact stages. Rendered here so the contract test checks the
  ## exact command the build records.
  result = "set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked"
  result.add(" && mkdir -p $out/" & SourceSerifOpentypeDir &
    " && cp unpacked/source-serif-4.005_Desktop/OTF/*.otf $out/" & SourceSerifOpentypeDir & "/")
  result.add(" && mkdir -p $out/" & SourceSerifTruetypeDir &
    " && cp unpacked/source-serif-4.005_Desktop/TTF/*.ttf $out/" & SourceSerifTruetypeDir & "/")
  result.add(" && mkdir -p $out/" & SourceSerifVariableDir &
    " && cp unpacked/source-serif-4.005_Desktop/VAR/*.otf $out/" & SourceSerifVariableDir & "/")
  result.add(" && mkdir -p $out/" & SourceSerifLicenseDir &
    " && cp unpacked/source-serif-4.005_Desktop/LICENSE.md $out/" & SourceSerifLicenseDir & "/")
  result.add(" && mkdir -p $out/share && for f in $out/usr/share/fonts/*/*/*; " &
    "do echo \"${f##*/fonts/}\"; done > $out/" & SourceSerifManifest)

package sourceSerifSource:
  versions:
    "4.005":
      sourceRevision = "4.005R"
      sourceUrl = "https://github.com/adobe-fonts/source-serif/releases/download/4.005R/source-serif-4.005_Desktop.zip"
      sourceRepository = "https://github.com/adobe-fonts/source-serif"

  fetch:
    url: "https://github.com/adobe-fonts/source-serif/releases/download/4.005R/source-serif-4.005_Desktop.zip"
    sha256: "549fdb8f9a682bd06944298621404969f6de77c2e422ff3b8244a1dcd6a0c425"
    dataFile: true

  nativeBuildDeps:
    "sh"
    "python3 >=3.8"
    "rm"
    "mkdir"
    "cp"

  buildDeps:
    discard

  config:
    discard

  files sourceSerifFonts:
    ## The installed font files, listed one per line relative to
    ## ``usr/share/fonts``; the fonts themselves are in the install tree.
    build:
      shell sourceSerifInstallCommand()

  runtimeDeps:
    discard
