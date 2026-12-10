## Fira Code 6.2, installed from upstream's release archive.
##
## The archive is the font set Nikita Prokopov publishes with the release
## (`Fira_Code_v6.2.zip`): six static TrueType weights (Light to Bold, plus
## the hinting-tuned Retina), one variable TrueType file covering the same
## weight range, and WOFF/WOFF2 web fonts with a CSS file. Nothing is
## compiled: the recipe verifies the archive, unpacks it and places the
## TrueType files under `usr/share/fonts/truetype/fira-code`. Font caches are
## left to the system's fontconfig. Every file is the `Fira Code` family.
##
## Digest: computed over bytes downloaded from the GitHub release asset;
## upstream publishes no checksum file. The unpacked archive reproduces the
## content hash Nixpkgs pins for the same asset
## (`sha256-UHOwZL9WpCHk6vZaqI/XfkZogKgycs5lWg1p0XdQt0A=`).
## Not built.
##
## Prior art: Nixpkgs `pkgs/by-name/fi/fira-code` fetches the same asset and
## installs `variable_ttf/` by default, `ttf/` when its `useVariableFont`
## argument is false. `useVariableFont` below is the same option with the same
## default. Like Nixpkgs, the web fonts are not installed. Spack has no
## package for it.
##
## A zip archive is not something the fetch's `tar` can read, so the fetch
## keeps the file whole (`dataFile`) and the build unpacks it with the
## interpreter's own `zipfile` module.

import repro_project_dsl

const
  FiraCodeVersion* = "6.2"
  FiraCodeUrl* =
    "https://github.com/tonsky/FiraCode/releases/download/6.2/Fira_Code_v6.2.zip"
  FiraCodeSha256* =
    "0949915ba8eb24d89fd93d10a7ff623f42830d7c5ffc3ecbf960e4ecad3e3e79"
  FiraCodeFontDir* = "usr/share/fonts/truetype/fira-code"
  FiraCodeUseVariableFontKey* = "package.firaCodeSource.useVariableFont"
    ## The key of the ``useVariableFont`` configurable the ``config:`` block
    ## declares.

func firaCodeInstallCommand*(useVariableFont = true): string =
  ## The shell that unpacks the verified archive and places the fonts.
  ## Rendered rather than written out so the build and the test cannot
  ## disagree. ``$extracted/source`` is the archive the fetch kept whole.
  let fontSubdir = if useVariableFont: "variable_ttf" else: "ttf"
  "rm -rf $out/unpacked $out/usr && " &
    "python3 -m zipfile -e $extracted/source $out/unpacked && " &
    "mkdir -p $out/" & FiraCodeFontDir & " && " &
    "cp $out/unpacked/" & fontSubdir & "/*.ttf $out/" & FiraCodeFontDir &
    "/ && rm -rf $out/unpacked"

proc firaCodeUseVariableFontRequested*(): bool =
  ## The ``useVariableFont`` configurable, ``true`` unless overridden.
  readConfigurable[bool](FiraCodeUseVariableFontKey)

package firaCodeSource:
  versions:
    "6.2":
      sourceRevision = "6.2"
      sourceUrl = FiraCodeUrl
      sourceRepository = "https://github.com/tonsky/FiraCode"

  fetch:
    url: FiraCodeUrl
    sha256: FiraCodeSha256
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
    ## Install the single variable font (`variable_ttf/`) instead of the six
    ## static weights (`ttf/`). Same option and default as Nixpkgs.
    useVariableFont: bool = true

  files firaCodeFonts:
    ## The installed font files, one path per line relative to the install
    ## root; the fonts themselves are published through the install tree.
    build:
      shell firaCodeInstallCommand(firaCodeUseVariableFontRequested())
      shell "mkdir -p $out/share && cd $out && find usr -type f | LC_ALL=C sort > share/firaCodeFonts && test -s share/firaCodeFonts"

  runtimeDeps:
    discard
