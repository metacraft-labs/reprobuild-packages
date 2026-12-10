## Victor Mono, installed from upstream's release archive.
##
## Victor Mono is a monospaced programming font by Rune Bjørnerås with
## semi-connected cursive italics and symbol ligatures, under the SIL Open
## Font License 1.1: seven weights, each upright, italic and oblique (21
## faces). Upstream attaches no assets to its GitHub releases; the tagged tree
## carries the built fonts as `public/VictorMonoAll.zip`, the archive the
## project's website offers, with the faces under `TTF` and `OTF`, web fonts
## under `WOFF`, `WOFF2` and `EOT`, and the licence text at the root. The
## fetch pins that file at the `v1.5.6` tag, as nixpkgs does.
##
## Digest: computed with `sha256sum` over the file downloaded from the URL
## below on 2026-12-10; upstream publishes no checksums. The unpacked archive
## has the NAR hash nixpkgs pins for the same release
## (`sha256-PnCCU7PO+XcxUk445sU5xVl8XqdSPJighjtDTqI6qiw=`).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## installed the 42 fonts and the licence, byte for byte the archive's, and
## `fc-cache` and `fc-list` over the installed `share/fonts` found the family.
##
## Prior art: nixpkgs `pkgs/by-name/vi/victor-mono/package.nix` installs the
## archive with its `installFonts` hook, TrueType under `share/fonts/truetype`
## and OpenType under `share/fonts/opentype`, and the web fonts into a separate
## `webfont` output. It takes no override arguments, so this recipe declares
## no configurables, and it leaves the web fonts out. Unlike nixpkgs, this
## recipe also installs the licence text, under `share/doc/victor-mono`: the
## OFL asks for it to travel with the fonts. Spack has no package for it.
##
## The fetch keeps the zip whole (`dataFile`), because the tarball fetch kind
## extracts with tar, and the build unpacks it with `unzip`, as nixpkgs'
## `fetchzip` does. Each format goes to a directory named after the package,
## the layout of the catalog's DejaVu recipe; every file is made 0644 whatever
## mode the zip recorded, and the build fails unless each directory holds
## exactly the 21 faces.
##
## No fontconfig cache is shipped. A cache records the directories it was
## made for and their modification times, so one made at build time would be
## stale wherever the fonts are installed and would make the output differ
## from build to build; `fc-cache` rebuilds it over the installed
## `share/fonts`.

import repro_project_dsl

const
  VictorMonoVersion* = "1.5.6"
  VictorMonoTag* = "v" & VictorMonoVersion
  VictorMonoSourceRepository* = "https://github.com/rubjo/victor-mono"
  VictorMonoSourceUrl* = "https://raw.githubusercontent.com/rubjo/victor-mono/" &
    VictorMonoTag & "/public/VictorMonoAll.zip"
  VictorMonoSourceHash* =
    "eab377ad3bcc7a202697c024ebb8c8728f99789c4f093d358f3d202052cc9496"
  VictorMonoNativeBuildDeps* = ["sh", "rm", "mkdir", "unzip", "chmod"]
  VictorMonoTrueTypeDir* = "share/fonts/truetype/victor-mono"
  VictorMonoOpenTypeDir* = "share/fonts/opentype/victor-mono"
  VictorMonoDocDir* = "share/doc/victor-mono"
  VictorMonoFaceCount* = 21
    ## Faces per format: seven weights, each upright, italic and oblique.
  VictorMonoFamilies* = ["Victor Mono"]
    ## The family names fontconfig reports for the installed files.

func fontCountCheck(dir, ext: string; count: int): string =
  ## A `shell` step that fails the build unless `$out/<dir>` holds exactly
  ## `count` files named `*.<ext>`.
  "set -- $out/" & dir & "/*." & ext & "; test \"$#\" -eq " & $count &
    " && test -f \"$1\" || { echo 'expected " & $count & " " & ext &
    " files in " & dir & "' >&2; exit 1; }"

package victorMonoSource:
  versions:
    "1.5.6":
      sourceRevision = VictorMonoTag
      sourceUrl = VictorMonoSourceUrl
      sourceRepository = VictorMonoSourceRepository

  fetch:
    url: VictorMonoSourceUrl
    sha256: VictorMonoSourceHash
    dataFile: true

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    ## Unpacks the release zip.
    "unzip"
    ## Gives every installed file mode 0644.
    "chmod"

  buildDeps:
    discard

  config:
    discard

  files fonts:
    ## `share/fonts/truetype/victor-mono/` and
    ## `share/fonts/opentype/victor-mono/`: the 21 faces as TrueType and as
    ## OpenType. The licence text goes to `share/doc/victor-mono/`.
    build:
      shell "rm -rf $out/share/fonts $out/" & VictorMonoDocDir &
        " && mkdir -p $out/" & VictorMonoTrueTypeDir & " $out/" &
        VictorMonoOpenTypeDir & " $out/" & VictorMonoDocDir
      shell "unzip -q -o -j $extracted/source 'TTF/*.ttf' -d $out/" &
        VictorMonoTrueTypeDir
      shell "unzip -q -o -j $extracted/source 'OTF/*.otf' -d $out/" &
        VictorMonoOpenTypeDir
      shell "unzip -q -o -j $extracted/source LICENSE.txt -d $out/" &
        VictorMonoDocDir
      shell "chmod 0644 $out/" & VictorMonoTrueTypeDir & "/* $out/" &
        VictorMonoOpenTypeDir & "/* $out/" & VictorMonoDocDir & "/*"
      shell fontCountCheck(VictorMonoTrueTypeDir, "ttf", VictorMonoFaceCount)
      shell fontCountCheck(VictorMonoOpenTypeDir, "otf", VictorMonoFaceCount)

  runtimeDeps:
    discard
