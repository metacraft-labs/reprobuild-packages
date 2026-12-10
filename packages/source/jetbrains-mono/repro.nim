## JetBrains Mono, version 2.304, installed from upstream's release archive.
##
## Installs the font families "JetBrains Mono" and "JetBrains Mono NL" (the
## variant without ligatures) under ``usr/share/fonts``, where fontconfig
## finds them; the font caches are left to the system. Nothing is compiled:
## upstream builds these fonts from their sources and publishes them as a
## release asset, and this recipe installs that asset's files.
##
## Source: https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip
## (tag ``v2.304`` of https://github.com/JetBrains/JetBrainsMono).
## Digest: upstream publishes no checksums for its release assets, so the
## SHA-256 below was computed over the 5,622,857 bytes downloaded from that URL
## on 2026-12-10.
## Verification: built in the cloud sandbox (V2).
##
## The archive is a zip, which the fetch step does not unpack, so it is fetched
## whole (``dataFile``) and the build unpacks it with Python's ``zipfile``
## module, as ``packages/source/python-msgspec`` does with its wheel.
##
## Prior art: Nixpkgs ``pkgs/by-name/je/jetbrains-mono/package.nix``
## (NixOS/nixpkgs@61edfbc1). Nixpkgs builds the fonts from the tagged sources
## with `gftools builder` and installs every TTF (static and variable) with
## its `installFonts` hook, the WOFF2 files going to a separate `webfont`
## output. `gftools` and its Python closure are not in this catalog, so this
## recipe installs the same TTFs from the archive upstream's release workflow
## built from that tag. The `webfonts` option stands in for the `webfont`
## output. Spack (spack/spack-packages@852af935) has no package for this
## font.

import repro_project_dsl

const
  JetBrainsMonoVersion* = "2.304"
  JetBrainsMonoArchiveUrl* =
    "https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip"
  JetBrainsMonoArchiveSha256* =
    "6f6376c6ed2960ea8a963cd7387ec9d76e3f629125bc33d1fdcd7eb7012f7bbf"
  JetBrainsMonoTruetypeDir* = "usr/share/fonts/truetype/jetbrains-mono"
  JetBrainsMonoWoff2Dir* = "usr/share/fonts/woff2/jetbrains-mono"
  JetBrainsMonoLicenseDir* = "usr/share/licenses/jetbrains-mono"
  JetBrainsMonoManifest* = "share/jetbrainsMonoFonts"
  JetBrainsMonoWebfontsConfigKey* =
    "package.jetbrainsMonoSource.webfonts"

func jetbrainsMonoInstallCommand*(webfonts = false): string =
  ## The one shell action of the build, run in the directory that holds the
  ## fetched archive as ``source``: unpack it with Python's ``zipfile``,
  ## copy the font files into their ``usr/share/fonts`` directories under
  ## ``$out`` (the engine mirrors ``$out/usr`` into the install tree), and
  ## list what was installed in ``$out/share/jetbrainsMonoFonts``, the file the
  ## ``files`` artifact stages. Rendered here so the contract test checks the
  ## exact command the build records.
  result = "set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked"
  result.add(" && mkdir -p $out/" & JetBrainsMonoTruetypeDir &
    " && cp unpacked/fonts/ttf/*.ttf unpacked/fonts/variable/*.ttf $out/" & JetBrainsMonoTruetypeDir & "/")
  if webfonts:
    result.add(" && mkdir -p $out/" & JetBrainsMonoWoff2Dir &
      " && cp unpacked/fonts/webfonts/*.woff2 $out/" & JetBrainsMonoWoff2Dir & "/")
  result.add(" && mkdir -p $out/" & JetBrainsMonoLicenseDir &
    " && cp unpacked/OFL.txt $out/" & JetBrainsMonoLicenseDir & "/")
  result.add(" && mkdir -p $out/share && for f in $out/usr/share/fonts/*/*/*; " &
    "do echo \"${f##*/fonts/}\"; done > $out/" & JetBrainsMonoManifest)

proc jetbrainsMonoWebfontsRequested*(): bool =
  ## The ``webfonts`` configurable, read through the key-only reader so a
  ## misspelt key fails instead of answering with a default.
  readConfigurable[bool](JetBrainsMonoWebfontsConfigKey)

package jetbrainsMonoSource:
  versions:
    "2.304":
      sourceRevision = "v2.304"
      sourceUrl = "https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip"
      sourceRepository = "https://github.com/JetBrains/JetBrainsMono"

  fetch:
    url: "https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip"
    sha256: "6f6376c6ed2960ea8a963cd7387ec9d76e3f629125bc33d1fdcd7eb7012f7bbf"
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
    ## Also install the WOFF2 web fonts under
    ## ``usr/share/fonts/woff2/jetbrains-mono``, as Nixpkgs' `webfont` output
    ## does. Off by default: desktop applications read the TTFs.
    webfonts: bool = false

  files jetbrainsMonoFonts:
    ## The installed font files, listed one per line relative to
    ## ``usr/share/fonts``; the fonts themselves are in the install tree.
    build:
      shell jetbrainsMonoInstallCommand(jetbrainsMonoWebfontsRequested())

  runtimeDeps:
    discard
