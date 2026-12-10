## Iosevka, installed from upstream's prebuilt release fonts.
##
## Iosevka is Belleve Invis's monospaced typeface for code and terminals,
## under the SIL Open Font License 1.1. Upstream builds it from its own
## JavaScript sources with Node and publishes the result in many packagings
## and variants; this recipe installs the prebuilt fonts rather than
## rebuilding them. It pins `PkgTTC-Iosevka-34.9.2.zip`: nine TrueType
## collections, one per weight from Thin to Heavy, each holding 18 faces (the
## default, Term and Fixed spacings, normal and extended widths, upright,
## italic and oblique).
##
## The collections share glyph data between faces: the zip is 144 MB (the
## same faces as separate TrueType files take 178 MB) and installs 512 MB.
## The single-file super-collection (`SuperTTC-Iosevka-34.9.2.zip`, 135 MB,
## 488 MB installed) is slightly smaller, but a program that uses any one face
## would map that whole file; the per-weight collections are also what
## nixpkgs installs.
##
## Digest: upstream's published checksums. The release's `SHA-256.txt` lists
## this digest for `PkgTTC-Iosevka-34.9.2.zip`, and `sha256sum` over the asset
## downloaded from the URL below on 2026-12-10 gives the same.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## installed the nine collections (512 MB), byte for byte the archive's, and
## `fc-cache` and `fc-list` over the installed `share/fonts` found the three
## families.
##
## Prior art: nixpkgs `pkgs/by-name/io/iosevka-bin/package.nix` fetches the
## `PkgTTC-<variant>-<version>.zip` asset of the same release line (34.9.0
## there) and unzips it into `share/fonts/truetype`. Its `variant` argument
## picks one of the ~90 published variants (Slab, Curly, Aile, Etoile, SS01 to
## SS18 and the `SGr-` style groups), each with its own pinned hash; this
## recipe pins the default variant and declares no configurables, because a
## recipe pins one archive. Another variant is another package with its own
## digest from `SHA-256.txt`. nixpkgs' `iosevka` builds the fonts from the
## npm sources instead, which this recipe does not. Spack has no package for
## it.
##
## The fetch keeps the zip whole (`dataFile`), because the tarball fetch kind
## extracts with tar, and the build unpacks it with `unzip`, as nixpkgs does,
## into a directory named after the package, the layout of the catalog's
## DejaVu recipe. Every file is made 0644 (the zip records no Unix modes), and
## the build fails unless the directory holds exactly the nine collections.
##
## No fontconfig cache is shipped. A cache records the directories it was
## made for and their modification times, so one made at build time would be
## stale wherever the fonts are installed and would make the output differ
## from build to build; `fc-cache` rebuilds it over the installed
## `share/fonts`.

import repro_project_dsl

const
  IosevkaVersion* = "34.9.2"
  IosevkaTag* = "v" & IosevkaVersion
  IosevkaSourceRepository* = "https://github.com/be5invis/Iosevka"
  IosevkaSourceUrl* = IosevkaSourceRepository & "/releases/download/" &
    IosevkaTag & "/PkgTTC-Iosevka-" & IosevkaVersion & ".zip"
  IosevkaSourceHash* =
    "3edb9b373e5e9fdf1eb4723a0fd8be3e7a72afc0a196a4af90a9ab8e688d00a2"
  IosevkaChecksumsUrl* = IosevkaSourceRepository & "/releases/download/" &
    IosevkaTag & "/SHA-256.txt"
    ## Upstream's checksum list for the release, where the digest above is
    ## published.
  IosevkaNativeBuildDeps* = ["sh", "rm", "mkdir", "unzip", "chmod"]
  IosevkaTrueTypeDir* = "share/fonts/truetype/iosevka"
  IosevkaCollectionCount* = 9
    ## One TrueType collection per weight, Thin to Heavy.
  IosevkaFamilies* = ["Iosevka", "Iosevka Term", "Iosevka Fixed"]
    ## The family names fontconfig reports for the installed files.

func fontCountCheck(dir, ext: string; count: int): string =
  ## A `shell` step that fails the build unless `$out/<dir>` holds exactly
  ## `count` files named `*.<ext>`.
  "set -- $out/" & dir & "/*." & ext & "; test \"$#\" -eq " & $count &
    " && test -f \"$1\" || { echo 'expected " & $count & " " & ext &
    " files in " & dir & "' >&2; exit 1; }"

package iosevkaSource:
  versions:
    "34.9.2":
      sourceRevision = IosevkaTag
      sourceUrl = IosevkaSourceUrl
      sourceRepository = IosevkaSourceRepository

  fetch:
    url: IosevkaSourceUrl
    sha256: IosevkaSourceHash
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
    discard

  files fonts:
    ## `share/fonts/truetype/iosevka/`: the nine TrueType collections.
    build:
      shell "rm -rf $out/share/fonts && mkdir -p $out/" & IosevkaTrueTypeDir
      shell "unzip -q -o -j $extracted/source '*.ttc' -d $out/" &
        IosevkaTrueTypeDir
      shell "chmod 0644 $out/" & IosevkaTrueTypeDir & "/*"
      shell fontCountCheck(IosevkaTrueTypeDir, "ttc", IosevkaCollectionCount)

  runtimeDeps:
    discard
