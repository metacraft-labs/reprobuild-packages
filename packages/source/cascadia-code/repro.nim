## Cascadia Code and Cascadia Mono, installed from upstream's release archive.
##
## Cascadia Code is Microsoft's monospaced font for terminals and editors, with
## programming ligatures; Cascadia Mono is the same design without them. Both
## come under the SIL Open Font License 1.1, and upstream also builds each with
## Powerline glyphs (`PL`) and with Nerd Fonts symbols (`NF`), so the release
## carries six families. Its asset `CascadiaCode-2407.24.zip` holds the built
## fonts: static instances of twelve styles per family under `ttf/static` and
## `otf/static` (72 files each), the variable TrueType fonts under `ttf` (an
## upright and an italic per family, 12 files) and web fonts under `woff2`.
##
## Digest: computed with `sha256sum` over the asset downloaded from the URL
## below on 2026-12-10; upstream publishes no checksums for its releases. The
## unpacked archive has the NAR hash nixpkgs pins for the same release
## (`sha256-bCQzGCvjSQ1TXFVC3w9VPXNtjM4h7lRvljVjX/w1TJ4=`).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## installed the 144 static instances, byte for byte the archive's, and
## `fc-cache` and `fc-list` over the installed `share/fonts` found all six
## families. The `variableFont` build has not been run.
##
## Prior art: nixpkgs `pkgs/by-name/ca/cascadia-code/package.nix` fetches the
## same asset. By default it installs the static OpenType instances under
## `share/fonts/opentype` and the static TrueType ones under
## `share/fonts/truetype`; its `useVariableFont` argument installs the variable
## TrueType fonts instead, and nothing else. The `variableFont` configurable
## below is that argument, with the same default. Neither installs the web
## fonts. Spack has no package for it.
##
## The fetch keeps the zip whole (`dataFile`), because the tarball fetch kind
## extracts with tar, and the build unpacks it with `unzip`, as nixpkgs'
## `fetchzip` does. Each format goes to a directory named after the package,
## the layout of the catalog's DejaVu recipe; every file is made 0644 whatever
## mode the zip recorded, and the build fails unless each directory holds
## exactly the files listed above.
##
## No fontconfig cache is shipped. A cache records the directories it was
## made for and their modification times, so one made at build time would be
## stale wherever the fonts are installed and would make the output differ
## from build to build; `fc-cache` rebuilds it over the installed
## `share/fonts`.

import repro_project_dsl

const
  CascadiaCodeVersion* = "2407.24"
  CascadiaCodeTag* = "v" & CascadiaCodeVersion
  CascadiaCodeSourceRepository* = "https://github.com/microsoft/cascadia-code"
  CascadiaCodeSourceUrl* = CascadiaCodeSourceRepository &
    "/releases/download/" & CascadiaCodeTag & "/CascadiaCode-" &
    CascadiaCodeVersion & ".zip"
  CascadiaCodeSourceHash* =
    "e67a68ee3386db63f48b9054bd196ea752bc6a4ebb4df35adce6733da50c8474"
  CascadiaCodeNativeBuildDeps* = ["sh", "rm", "mkdir", "unzip", "chmod"]
  CascadiaCodeTrueTypeDir* = "share/fonts/truetype/cascadia-code"
  CascadiaCodeOpenTypeDir* = "share/fonts/opentype/cascadia-code"
  CascadiaCodeStaticCount* = 72
    ## Static instances per format: six families, twelve styles each.
  CascadiaCodeVariableCount* = 12
    ## Variable fonts: an upright and an italic per family.
  CascadiaCodeFamilies* = [
    "Cascadia Code", "Cascadia Code NF", "Cascadia Code PL",
    "Cascadia Mono", "Cascadia Mono NF", "Cascadia Mono PL",
  ]
    ## The family names fontconfig reports for the installed files.
  CascadiaCodeVariableFontConfigKey* = "package.cascadiaCodeSource.variableFont"
    ## The key of the `variableFont` configurable the `config:` block below
    ## declares.

func fontCountCheck(dir, ext: string; count: int): string =
  ## A `shell` step that fails the build unless `$out/<dir>` holds exactly
  ## `count` files named `*.<ext>`.
  "set -- $out/" & dir & "/*." & ext & "; test \"$#\" -eq " & $count &
    " && test -f \"$1\" || { echo 'expected " & $count & " " & ext &
    " files in " & dir & "' >&2; exit 1; }"

func cascadiaCodeInstallCommands*(variableFont = false): seq[string] =
  ## The `shell` steps of the `fonts` build. By default they install the
  ## static TrueType and OpenType instances; with `variableFont` the variable
  ## TrueType fonts alone, as nixpkgs' `useVariableFont` does.
  if variableFont:
    @[
      "rm -rf $out/share/fonts && mkdir -p $out/" & CascadiaCodeTrueTypeDir,
      "unzip -q -o -j $extracted/source 'ttf/*.ttf' -x 'ttf/static/*' -d $out/" &
        CascadiaCodeTrueTypeDir,
      "chmod 0644 $out/" & CascadiaCodeTrueTypeDir & "/*",
      fontCountCheck(CascadiaCodeTrueTypeDir, "ttf", CascadiaCodeVariableCount),
    ]
  else:
    @[
      "rm -rf $out/share/fonts && mkdir -p $out/" & CascadiaCodeTrueTypeDir &
        " $out/" & CascadiaCodeOpenTypeDir,
      "unzip -q -o -j $extracted/source 'ttf/static/*.ttf' -d $out/" &
        CascadiaCodeTrueTypeDir,
      "unzip -q -o -j $extracted/source 'otf/static/*.otf' -d $out/" &
        CascadiaCodeOpenTypeDir,
      "chmod 0644 $out/" & CascadiaCodeTrueTypeDir & "/* $out/" &
        CascadiaCodeOpenTypeDir & "/*",
      fontCountCheck(CascadiaCodeTrueTypeDir, "ttf", CascadiaCodeStaticCount),
      fontCountCheck(CascadiaCodeOpenTypeDir, "otf", CascadiaCodeStaticCount),
    ]

proc variableFontRequested*(): bool =
  ## Whether this build installs the variable fonts: the `variableFont`
  ## configurable, `false` unless overridden. Read through the key-only
  ## reader, so a misspelt key fails instead of answering with a default.
  readConfigurable[bool](CascadiaCodeVariableFontConfigKey)

package cascadiaCodeSource:
  versions:
    "2407.24":
      sourceRevision = CascadiaCodeTag
      sourceUrl = CascadiaCodeSourceUrl
      sourceRepository = CascadiaCodeSourceRepository

  fetch:
    url: CascadiaCodeSourceUrl
    sha256: CascadiaCodeSourceHash
    dataFile: true

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    ## Unpacks the release zip.
    "unzip"
    ## Gives every installed font file mode 0644.
    "chmod"

  buildDeps:
    discard

  config:
    ## Installs the twelve variable TrueType fonts instead of the static
    ## TrueType and OpenType instances: nixpkgs' `useVariableFont`, off by
    ## default as there.
    variableFont: bool = false

  files fonts:
    ## `share/fonts/truetype/cascadia-code/` and
    ## `share/fonts/opentype/cascadia-code/`: the static instances of all six
    ## families; with `variableFont`, the variable TrueType fonts alone.
    build:
      for command in cascadiaCodeInstallCommands(variableFontRequested()):
        shell command

  runtimeDeps:
    discard
