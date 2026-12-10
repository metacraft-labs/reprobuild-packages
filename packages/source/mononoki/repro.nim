## mononoki, installed from upstream's release archive.
##
## mononoki is a monospaced font for programming and code review by Matthias
## Tellen, under the SIL Open Font License 1.1. Upstream publishes the built
## fonts as the release asset `mononoki.zip`: Regular, Bold, Italic and Bold
## Italic, each as TrueType and as OpenType, at the archive root.
##
## Digest: computed with `sha256sum` over the asset downloaded from the URL
## below on 2026-12-10; upstream publishes no checksums for its releases. The
## unpacked archive has the NAR hash nixpkgs pins for the same release
## (`sha256-HQM9rzIJXLOScPEXZu0MzRlblLfbVVNJ+YvpONxXuwQ=`).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## installed the eight fonts, byte for byte the archive's, and `fc-cache` and
## `fc-list` over the installed `share/fonts` found the family.
##
## Prior art: nixpkgs `pkgs/by-name/mo/mononoki/package.nix` fetches the same
## asset and installs it with its `installFonts` hook, TrueType under
## `share/fonts/truetype` and OpenType under `share/fonts/opentype`. It takes
## no override arguments, so this recipe declares no configurables. Spack has
## no package for it.
##
## The fetch keeps the zip whole (`dataFile`), because the tarball fetch kind
## extracts with tar, and the build unpacks it with `unzip`, as nixpkgs'
## `fetchzip` does. Each format goes to a directory named after the package,
## the layout of the catalog's DejaVu recipe; every file is made 0644 whatever
## mode the zip recorded, and the build fails unless each directory holds
## exactly the four faces.
##
## No fontconfig cache is shipped. A cache records the directories it was
## made for and their modification times, so one made at build time would be
## stale wherever the fonts are installed and would make the output differ
## from build to build; `fc-cache` rebuilds it over the installed
## `share/fonts`.

import repro_project_dsl

const
  MononokiVersion* = "1.6"
  MononokiSourceRepository* = "https://github.com/madmalik/mononoki"
  MononokiSourceUrl* = MononokiSourceRepository & "/releases/download/" &
    MononokiVersion & "/mononoki.zip"
  MononokiSourceHash* =
    "86549faebfd9231c3bd0942038cb1f717f5186729c9a54d0045e36b996c1a355"
  MononokiNativeBuildDeps* = ["sh", "rm", "mkdir", "unzip", "chmod"]
  MononokiTrueTypeDir* = "share/fonts/truetype/mononoki"
  MononokiOpenTypeDir* = "share/fonts/opentype/mononoki"
  MononokiFaceCount* = 4
    ## Faces per format: Regular, Bold, Italic and Bold Italic.
  MononokiFamilies* = ["mononoki"]
    ## The family names fontconfig reports for the installed files.

func fontCountCheck(dir, ext: string; count: int): string =
  ## A `shell` step that fails the build unless `$out/<dir>` holds exactly
  ## `count` files named `*.<ext>`.
  "set -- $out/" & dir & "/*." & ext & "; test \"$#\" -eq " & $count &
    " && test -f \"$1\" || { echo 'expected " & $count & " " & ext &
    " files in " & dir & "' >&2; exit 1; }"

package mononokiSource:
  versions:
    "1.6":
      sourceRevision = MononokiVersion
      sourceUrl = MononokiSourceUrl
      sourceRepository = MononokiSourceRepository

  fetch:
    url: MononokiSourceUrl
    sha256: MononokiSourceHash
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
    ## `share/fonts/truetype/mononoki/` and `share/fonts/opentype/mononoki/`:
    ## the four faces as TrueType and as OpenType.
    build:
      shell "rm -rf $out/share/fonts && mkdir -p $out/" &
        MononokiTrueTypeDir & " $out/" & MononokiOpenTypeDir
      shell "unzip -q -o -j $extracted/source '*.ttf' -d $out/" &
        MononokiTrueTypeDir
      shell "unzip -q -o -j $extracted/source '*.otf' -d $out/" &
        MononokiOpenTypeDir
      shell "chmod 0644 $out/" & MononokiTrueTypeDir & "/* $out/" &
        MononokiOpenTypeDir & "/*"
      shell fontCountCheck(MononokiTrueTypeDir, "ttf", MononokiFaceCount)
      shell fontCountCheck(MononokiOpenTypeDir, "otf", MononokiFaceCount)

  runtimeDeps:
    discard
