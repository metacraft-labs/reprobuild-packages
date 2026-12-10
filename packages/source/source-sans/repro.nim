## Source Sans 3, version 3.052, installed from upstream's release archive.
##
## Installs the font families "Source Sans 3" (14 upright and italic weights)
## under ``usr/share/fonts``, where fontconfig finds them; the font caches
## are left to the system. Nothing is compiled: upstream builds these fonts
## from their sources and publishes them as a release asset, and this recipe
## installs that asset's files.
##
## Source: https://github.com/adobe-fonts/source-sans/releases/download/3.052R/OTF-source-sans-3.052R.zip
## (tag ``3.052R`` of https://github.com/adobe-fonts/source-sans).
## Digest: upstream publishes no checksums for its release assets, so the
## SHA-256 below was computed over the 2,387,997 bytes downloaded from that URL
## on 2026-12-10.
## Verification: built in the cloud sandbox (V2).
##
## The archive is a zip, which the fetch step does not unpack, so it is fetched
## whole (``dataFile``) and the build unpacks it with Python's ``zipfile``
## module, as ``packages/source/python-msgspec`` does with its wheel.
##
## Prior art: Nixpkgs ``pkgs/by-name/so/source-sans/package.nix``
## (NixOS/nixpkgs@61edfbc1). Nixpkgs fetches the repository archive of the
## `3.052R` tag and installs every OTF and TTF in it (static and variable)
## with `installFonts`, the WOFF files going to a `webfont` output. This
## recipe takes upstream's OTF release asset instead: one archive, the static
## OpenType files Adobe recommends for desktop use, and no second copy of
## each face in TrueType outlines for fontconfig to choose between. Spack
## (spack/spack-packages@852af935) has no package for this font.

import repro_project_dsl

const
  SourceSansVersion* = "3.052"
  SourceSansArchiveUrl* =
    "https://github.com/adobe-fonts/source-sans/releases/download/3.052R/OTF-source-sans-3.052R.zip"
  SourceSansArchiveSha256* =
    "a4ebbdea20b08ccbd7bf3665a9462454eefdd01d9a6307129d3b3d4672981074"
  SourceSansOpentypeDir* = "usr/share/fonts/opentype/source-sans"
  SourceSansManifest* = "share/sourceSansFonts"

func sourceSansInstallCommand*(): string =
  ## The one shell action of the build, run in the directory that holds the
  ## fetched archive as ``source``: unpack it with Python's ``zipfile``,
  ## copy the font files into their ``usr/share/fonts`` directories under
  ## ``$out`` (the engine mirrors ``$out/usr`` into the install tree), and
  ## list what was installed in ``$out/share/sourceSansFonts``, the file the
  ## ``files`` artifact stages. Rendered here so the contract test checks the
  ## exact command the build records.
  result = "set -eu && rm -rf unpacked && python3 -m zipfile -e source unpacked"
  result.add(" && mkdir -p $out/" & SourceSansOpentypeDir &
    " && cp unpacked/OTF/*.otf $out/" & SourceSansOpentypeDir & "/")
  result.add(" && mkdir -p $out/share && for f in $out/usr/share/fonts/*/*/*; " &
    "do echo \"${f##*/fonts/}\"; done > $out/" & SourceSansManifest)

package sourceSansSource:
  versions:
    "3.052":
      sourceRevision = "3.052R"
      sourceUrl = "https://github.com/adobe-fonts/source-sans/releases/download/3.052R/OTF-source-sans-3.052R.zip"
      sourceRepository = "https://github.com/adobe-fonts/source-sans"

  fetch:
    url: "https://github.com/adobe-fonts/source-sans/releases/download/3.052R/OTF-source-sans-3.052R.zip"
    sha256: "a4ebbdea20b08ccbd7bf3665a9462454eefdd01d9a6307129d3b3d4672981074"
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

  files sourceSansFonts:
    ## The installed font files, listed one per line relative to
    ## ``usr/share/fonts``; the fonts themselves are in the install tree.
    build:
      shell sourceSansInstallCommand()

  runtimeDeps:
    discard
