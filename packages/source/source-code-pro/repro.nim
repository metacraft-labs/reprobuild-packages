## Source Code Pro, version 2.042, installed from upstream's release archive.
##
## Installs the font families "Source Code Pro" (14 upright and italic
## weights) under ``usr/share/fonts``, where fontconfig finds them; the font
## caches are left to the system. Nothing is compiled: upstream builds these
## fonts from their sources and publishes them as a release asset, and this
## recipe installs that asset's files.
##
## Source: https://github.com/adobe-fonts/source-code-pro/releases/download/2.042R-u%2F1.062R-i%2F1.026R-vf/OTF-source-code-pro-2.042R-u_1.062R-i.zip
## (tag ``2.042R-u/1.062R-i/1.026R-vf`` of https://github.com/adobe-fonts/source-code-pro).
## Digest: upstream publishes no checksums for its release assets, so the
## SHA-256 below was computed over the 1,152,928 bytes downloaded from that URL
## on 2026-12-10.
## Verification: built in the cloud sandbox (V2).
##
## The archive is a zip, which the fetch step does not unpack, so it is fetched
## whole (``dataFile``) and the build unpacks it with Python's ``zipfile``
## module, as ``packages/source/python-msgspec`` does with its wheel.
##
## Prior art: Nixpkgs ``pkgs/by-name/so/source-code-pro/package.nix``
## (NixOS/nixpkgs@61edfbc1). Nixpkgs fetches this same OTF release archive
## and installs its OpenType files with `installFonts`; this recipe does the
## same. The version is the upright roman's (2.042); the italics are 1.062.
## Spack (spack/spack-packages@852af935) has no package for this font.

import repro_project_dsl

const
  SourceCodeProVersion* = "2.042"
  SourceCodeProArchiveUrl* =
    "https://github.com/adobe-fonts/source-code-pro/releases/download/2.042R-u%2F1.062R-i%2F1.026R-vf/OTF-source-code-pro-2.042R-u_1.062R-i.zip"
  SourceCodeProArchiveSha256* =
    "754a2e3ebb945ae905d720ac5896b3b34acc9546dd6551ef9536869788629dae"
  SourceCodeProOpentypeDir* = "usr/share/fonts/opentype/source-code-pro"
  SourceCodeProManifest* = "share/sourceCodeProFonts"

func sourceCodeProInstallCommand*(): string =
  ## The one shell action of the build, run in the directory that holds the
  ## fetched archive as ``source``: unpack it with Python's ``zipfile``,
  ## copy the font files into their ``usr/share/fonts`` directories under
  ## ``$out`` (the engine mirrors ``$out/usr`` into the install tree), and
  ## list what was installed in ``$out/share/sourceCodeProFonts``, the file the
  ## ``files`` artifact stages. Rendered here so the contract test checks the
  ## exact command the build records.
  result = "set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked"
  result.add(" && mkdir -p $out/" & SourceCodeProOpentypeDir &
    " && cp unpacked/OTF/*.otf $out/" & SourceCodeProOpentypeDir & "/")
  result.add(" && mkdir -p $out/share && for f in $out/usr/share/fonts/*/*/*; " &
    "do echo \"${f##*/fonts/}\"; done > $out/" & SourceCodeProManifest)

package sourceCodeProSource:
  versions:
    "2.042":
      sourceRevision = "2.042R-u/1.062R-i/1.026R-vf"
      sourceUrl = "https://github.com/adobe-fonts/source-code-pro/releases/download/2.042R-u%2F1.062R-i%2F1.026R-vf/OTF-source-code-pro-2.042R-u_1.062R-i.zip"
      sourceRepository = "https://github.com/adobe-fonts/source-code-pro"

  fetch:
    url: "https://github.com/adobe-fonts/source-code-pro/releases/download/2.042R-u%2F1.062R-i%2F1.026R-vf/OTF-source-code-pro-2.042R-u_1.062R-i.zip"
    sha256: "754a2e3ebb945ae905d720ac5896b3b34acc9546dd6551ef9536869788629dae"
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

  files sourceCodeProFonts:
    ## The installed font files, listed one per line relative to
    ## ``usr/share/fonts``; the fonts themselves are in the install tree.
    build:
      shell sourceCodeProInstallCommand()

  runtimeDeps:
    discard
