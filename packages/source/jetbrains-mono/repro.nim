## JetBrains Mono 2.304, installed from upstream's release archive.
##
## The archive is the font set JetBrains publishes with the release
## (`JetBrainsMono-2.304.zip`): 32 static TrueType files (the `JetBrains Mono`
## family and its no-ligature `JetBrains Mono NL` sibling, 8 weights each,
## upright and italic), the two variable TrueType files (`[wght]` axis,
## upright and italic) and WOFF2 web fonts. Nothing is compiled: the recipe
## verifies the archive, unpacks it and places the TrueType files under
## `usr/share/fonts/truetype/jetbrains-mono`. Font caches are left to the
## system's fontconfig.
##
## Digest: computed over bytes downloaded from the GitHub release asset;
## upstream publishes no checksum file. Each of the 34 font files is
## byte-identical to the file of the same path in the upstream `v2.304` tag.
## Not built.
##
## Prior art: Nixpkgs `pkgs/by-name/je/jetbrains-mono` builds the same tag with
## gftools and installs the static and variable TrueType files into its main
## output, the web fonts into a separate `webfont` output. This recipe takes
## upstream's prebuilt files instead of running gftools, which the catalog
## does not package; the files are the ones the tag records. `webfonts`
## mirrors the separate output: off by default, on adds the WOFF2 files under
## `usr/share/fonts/woff2/jetbrains-mono`. Spack has no package for it.
##
## A zip archive is not something the fetch's `tar` can read, so the fetch
## keeps the file whole (`dataFile`) and the build unpacks it with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  JetBrainsMonoVersion* = "2.304"
  JetBrainsMonoUrl* =
    "https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip"
  JetBrainsMonoSha256* =
    "6f6376c6ed2960ea8a963cd7387ec9d76e3f629125bc33d1fdcd7eb7012f7bbf"
  JetBrainsMonoFontDir* = "usr/share/fonts/truetype/jetbrains-mono"
  JetBrainsMonoWebfontDir* = "usr/share/fonts/woff2/jetbrains-mono"
  JetBrainsMonoWebfontsKey* = "package.jetbrainsMonoSource.webfonts"
    ## The key of the ``webfonts`` configurable the ``config:`` block declares.

func jetbrainsMonoInstallCommand*(webfonts = false): string =
  ## The shell that unpacks the verified archive and places the fonts.
  ## Rendered rather than written out so the build and the test cannot
  ## disagree. ``$extracted/source`` is the archive the fetch kept whole.
  result = "rm -rf $out/unpacked $out/usr && " &
    "python3 -m zipfile -e $extracted/source $out/unpacked && " &
    "mkdir -p $out/" & JetBrainsMonoFontDir & " && " &
    "cp $out/unpacked/fonts/ttf/*.ttf $out/unpacked/fonts/variable/*.ttf " &
    "$out/" & JetBrainsMonoFontDir & "/"
  if webfonts:
    result.add(" && mkdir -p $out/" & JetBrainsMonoWebfontDir &
      " && cp $out/unpacked/fonts/webfonts/*.woff2 $out/" &
      JetBrainsMonoWebfontDir & "/")
  result.add(" && rm -rf $out/unpacked")

proc jetbrainsMonoWebfontsRequested*(): bool =
  ## The ``webfonts`` configurable, ``false`` unless overridden.
  readConfigurable[bool](JetBrainsMonoWebfontsKey)

package jetbrainsMonoSource:
  versions:
    "2.304":
      sourceRevision = "v2.304"
      sourceUrl = JetBrainsMonoUrl
      sourceRepository = "https://github.com/JetBrains/JetBrainsMono"

  fetch:
    url: JetBrainsMonoUrl
    sha256: JetBrainsMonoSha256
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
    ## Also install the WOFF2 web fonts (Nixpkgs' separate `webfont` output).
    webfonts: bool = false

  files jetbrainsMonoFonts:
    ## The installed font files, one path per line relative to the install
    ## root; the fonts themselves are published through the install tree.
    build:
      shell jetbrainsMonoInstallCommand(jetbrainsMonoWebfontsRequested())
      shell "mkdir -p $out/share && cd $out && find usr -type f | LC_ALL=C sort > share/jetbrainsMonoFonts && test -s share/jetbrainsMonoFonts"

  runtimeDeps:
    discard
