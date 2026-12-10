## Source Sans 3 (3.052), installed from upstream's release archive.
##
## Adobe publishes the `3.052R` release as separate OpenType, TrueType,
## variable-font and web-font archives; this recipe takes the OpenType one
## (`OTF-source-sans-3.052R.zip`): 14 static CFF-flavoured OpenType files,
## seven weights from ExtraLight to Black, upright and italic, all the
## `Source Sans 3` family. Nothing is compiled: the recipe verifies the
## archive, unpacks it and places the `.otf` files under
## `usr/share/fonts/opentype/source-sans` (the macOS `.DS_Store` and
## `__MACOSX` entries in the archive are left out).
## Font caches are left to the system's fontconfig.
##
## Digest: computed over bytes downloaded from the GitHub release asset;
## upstream publishes no checksum file. Each of the 14 font files is
## byte-identical to the file of the same path in the upstream `3.052R` tag.
## Not built.
##
## Prior art: Nixpkgs `pkgs/by-name/so/source-sans` fetches the `3.052R` tag
## tree and installs every OpenType and TrueType file in it (static OTF and
## TTF and the variable fonts), the web fonts into a separate `webfont`
## output. A fetch here pins one archive, and the tag tree is not a release
## asset, so this recipe installs the OpenType set only, as the catalog's
## `source-code-pro` does; it carries the same `Source Sans 3` family
## without the TrueType duplicates. Spack has no package for it.
##
## A zip archive is not something the fetch's `tar` can read, so the fetch
## keeps the file whole (`dataFile`) and the build unpacks it with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  SourceSansVersion* = "3.052"
  SourceSansUrl* =
    "https://github.com/adobe-fonts/source-sans/releases/download/3.052R/OTF-source-sans-3.052R.zip"
  SourceSansSha256* =
    "a4ebbdea20b08ccbd7bf3665a9462454eefdd01d9a6307129d3b3d4672981074"
  SourceSansFontDir* = "usr/share/fonts/opentype/source-sans"

func sourceSansInstallCommand*(): string =
  ## The shell that unpacks the verified archive and places the fonts.
  ## ``$extracted/source`` is the archive the fetch kept whole.
  "rm -rf $out/unpacked $out/usr && " &
    "python3 -m zipfile -e $extracted/source $out/unpacked && " &
    "mkdir -p $out/" & SourceSansFontDir & " && " &
    "cp $out/unpacked/OTF/*.otf $out/" & SourceSansFontDir &
    "/ && rm -rf $out/unpacked"

package sourceSansSource:
  versions:
    "3.052":
      sourceRevision = "3.052R"
      sourceUrl = SourceSansUrl
      sourceRepository = "https://github.com/adobe-fonts/source-sans"

  fetch:
    url: SourceSansUrl
    sha256: SourceSansSha256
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

  files sourceSansFonts:
    ## The installed font files, one path per line relative to the install
    ## root; the fonts themselves are published through the install tree.
    build:
      shell sourceSansInstallCommand()
      shell "mkdir -p $out/share && cd $out && find usr -type f | LC_ALL=C sort > share/sourceSansFonts && test -s share/sourceSansFonts"

  runtimeDeps:
    discard
