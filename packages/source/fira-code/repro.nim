## Fira Code, version 6.2, installed from upstream's release archive.
##
## Installs the font families "Fira Code" under ``usr/share/fonts``, where
## fontconfig finds them; the font caches are left to the system. Nothing is
## compiled: upstream builds these fonts from their sources and publishes
## them as a release asset, and this recipe installs that asset's files.
##
## Source: https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip
## (tag ``6.2`` of https://github.com/tonsky/FiraCode).
## Digest: upstream publishes no checksums for its release assets, so the
## SHA-256 below was computed over the 2,462,987 bytes downloaded from that URL
## on 2026-12-10.
## Verification: built in the cloud sandbox (V2).
##
## The archive is a zip, which the fetch step does not unpack, so it is fetched
## whole (``dataFile``) and the build unpacks it with Python's ``zipfile``
## module, as ``packages/source/python-msgspec`` does with its wheel.
##
## Prior art: Nixpkgs ``pkgs/by-name/fi/fira-code/package.nix``
## (NixOS/nixpkgs@61edfbc1). Nixpkgs fetches the same release archive and, by
## default (`useVariableFont ? true`), installs only the variable TTF,
## because the static TTFs duplicate its instances. The `variableFont` option
## mirrors that switch with the same default; off, it installs the six static
## TTFs (Light, Regular, Retina, Medium, SemiBold, Bold) instead. Spack
## (spack/spack-packages@852af935) has no package for this font.

import repro_project_dsl

const
  FiraCodeVersion* = "6.2"
  FiraCodeArchiveUrl* =
    "https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip"
  FiraCodeArchiveSha256* =
    "0949915ba8eb24d89fd93d10a7ff623f42830d7c5ffc3ecbf960e4ecad3e3e79"
  FiraCodeTruetypeDir* = "usr/share/fonts/truetype/fira-code"
  FiraCodeManifest* = "share/firaCodeFonts"
  FiraCodeVariableFontConfigKey* =
    "package.firaCodeSource.variableFont"

func firaCodeInstallCommand*(variableFont = true): string =
  ## The one shell action of the build, run in the directory that holds the
  ## fetched archive as ``source``: unpack it with Python's ``zipfile``,
  ## copy the font files into their ``usr/share/fonts`` directories under
  ## ``$out`` (the engine mirrors ``$out/usr`` into the install tree), and
  ## list what was installed in ``$out/share/firaCodeFonts``, the file the
  ## ``files`` artifact stages. Rendered here so the contract test checks the
  ## exact command the build records.
  result = "set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked"
  if variableFont:
    result.add(" && mkdir -p $out/" & FiraCodeTruetypeDir &
      " && cp unpacked/variable_ttf/FiraCode-VF.ttf $out/" & FiraCodeTruetypeDir & "/")
  else:
    result.add(" && mkdir -p $out/" & FiraCodeTruetypeDir &
      " && cp unpacked/ttf/*.ttf $out/" & FiraCodeTruetypeDir & "/")
  result.add(" && mkdir -p $out/share && for f in $out/usr/share/fonts/*/*/*; " &
    "do echo \"${f##*/fonts/}\"; done > $out/" & FiraCodeManifest)

proc firaCodeVariableFontRequested*(): bool =
  ## The ``variableFont`` configurable, read through the key-only reader so a
  ## misspelt key fails instead of answering with a default.
  readConfigurable[bool](FiraCodeVariableFontConfigKey)

package firaCodeSource:
  versions:
    "6.2":
      sourceRevision = "6.2"
      sourceUrl = "https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip"
      sourceRepository = "https://github.com/tonsky/FiraCode"

  fetch:
    url: "https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip"
    sha256: "0949915ba8eb24d89fd93d10a7ff623f42830d7c5ffc3ecbf960e4ecad3e3e79"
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
    ## Install the variable TTF (``FiraCode-VF.ttf``), as Nixpkgs'
    ## ``useVariableFont`` does by default. Off: the six static TTFs.
    variableFont: bool = true

  files firaCodeFonts:
    ## The installed font files, listed one per line relative to
    ## ``usr/share/fonts``; the fonts themselves are in the install tree.
    build:
      shell firaCodeInstallCommand(firaCodeVariableFontRequested())

  runtimeDeps:
    discard
