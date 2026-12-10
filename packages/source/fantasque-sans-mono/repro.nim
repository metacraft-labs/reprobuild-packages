## Fantasque Sans Mono, installed from upstream's release archive.
##
## Fantasque Sans Mono is a monospaced programming font by Jany Belluz with a
## handwriting feel, under the SIL Open Font License 1.1: Regular, Bold,
## Italic and Bold Italic. Upstream publishes the built fonts in four variants
## that differ in the `k` glyph and the line height, each as a zip and as a
## tarball; this recipe pins `FantasqueSansMono-Normal.zip`, the default
## design, as nixpkgs does. It holds the faces under `TTF` and `OTF`, web fonts
## under `Webfonts`, and the README, changelog and licence text at the root.
##
## Digest: computed with `sha256sum` over the asset downloaded from the URL
## below on 2026-12-10; upstream publishes no checksums for its releases. The
## unpacked archive has the NAR hash nixpkgs pins for the same release
## (`sha256-MNXZoDPi24xXHXGVADH16a3vZmFhwX0Htz02+46hWFc=`).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## installed the eight fonts and the three documents, byte for byte the
## archive's, and `fc-cache` and `fc-list` over the installed `share/fonts`
## found the family.
##
## Prior art: nixpkgs `pkgs/by-name/fa/fantasque-sans-mono/package.nix`
## fetches the same asset and installs it with its `installFonts` hook,
## TrueType under `share/fonts/truetype` and OpenType under
## `share/fonts/opentype`; the web fonts go to a separate `webfont` output and
## the `*.md` and `*.txt` files to a `doc` output, under
## `share/doc/fantasque-sans-mono-1.8.0`. It takes no override arguments, so
## this recipe declares no configurables. It installs the same documents under
## `share/doc/fantasque-sans-mono` and leaves the web fonts out. Spack has no
## package for it.
##
## The fetch keeps the zip whole (`dataFile`), because the tarball fetch kind
## extracts with tar, and the build unpacks it with `unzip`, as nixpkgs'
## `fetchzip` does. Each format goes to a directory named after the package,
## the layout of the catalog's DejaVu recipe; every file is made 0644 whatever
## mode the zip recorded (this one records 0664), and the build fails unless
## each directory holds exactly the four faces.
##
## No fontconfig cache is shipped. A cache records the directories it was
## made for and their modification times, so one made at build time would be
## stale wherever the fonts are installed and would make the output differ
## from build to build; `fc-cache` rebuilds it over the installed
## `share/fonts`.

import repro_project_dsl

const
  FantasqueSansMonoVersion* = "1.8.0"
  FantasqueSansMonoTag* = "v" & FantasqueSansMonoVersion
  FantasqueSansMonoSourceRepository* = "https://github.com/belluzj/fantasque-sans"
  FantasqueSansMonoSourceUrl* = FantasqueSansMonoSourceRepository &
    "/releases/download/" & FantasqueSansMonoTag &
    "/FantasqueSansMono-Normal.zip"
  FantasqueSansMonoSourceHash* =
    "84be689e231ff773ed9d352e83dccd8151d9e445f1cb0b88cb0e9330fc4d9cfc"
  FantasqueSansMonoNativeBuildDeps* = ["sh", "rm", "mkdir", "unzip", "chmod"]
  FantasqueSansMonoTrueTypeDir* = "share/fonts/truetype/fantasque-sans-mono"
  FantasqueSansMonoOpenTypeDir* = "share/fonts/opentype/fantasque-sans-mono"
  FantasqueSansMonoDocDir* = "share/doc/fantasque-sans-mono"
  FantasqueSansMonoFaceCount* = 4
    ## Faces per format: Regular, Bold, Italic and Bold Italic.
  FantasqueSansMonoFamilies* = ["Fantasque Sans Mono"]
    ## The family names fontconfig reports for the installed files.

func fontCountCheck(dir, ext: string; count: int): string =
  ## A `shell` step that fails the build unless `$out/<dir>` holds exactly
  ## `count` files named `*.<ext>`.
  "set -- $out/" & dir & "/*." & ext & "; test \"$#\" -eq " & $count &
    " && test -f \"$1\" || { echo 'expected " & $count & " " & ext &
    " files in " & dir & "' >&2; exit 1; }"

package fantasqueSansMonoSource:
  versions:
    "1.8.0":
      sourceRevision = FantasqueSansMonoTag
      sourceUrl = FantasqueSansMonoSourceUrl
      sourceRepository = FantasqueSansMonoSourceRepository

  fetch:
    url: FantasqueSansMonoSourceUrl
    sha256: FantasqueSansMonoSourceHash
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
    ## `share/fonts/truetype/fantasque-sans-mono/` and
    ## `share/fonts/opentype/fantasque-sans-mono/`: the four faces as TrueType
    ## and as OpenType. The README, changelog and licence text go to
    ## `share/doc/fantasque-sans-mono/`.
    build:
      shell "rm -rf $out/share/fonts $out/" & FantasqueSansMonoDocDir &
        " && mkdir -p $out/" & FantasqueSansMonoTrueTypeDir & " $out/" &
        FantasqueSansMonoOpenTypeDir & " $out/" & FantasqueSansMonoDocDir
      shell "unzip -q -o -j $extracted/source 'TTF/*.ttf' -d $out/" &
        FantasqueSansMonoTrueTypeDir
      shell "unzip -q -o -j $extracted/source 'OTF/*.otf' -d $out/" &
        FantasqueSansMonoOpenTypeDir
      shell "unzip -q -o -j $extracted/source README.md CHANGELOG.md " &
        "LICENSE.txt -d $out/" & FantasqueSansMonoDocDir
      shell "chmod 0644 $out/" & FantasqueSansMonoTrueTypeDir & "/* $out/" &
        FantasqueSansMonoOpenTypeDir & "/* $out/" & FantasqueSansMonoDocDir &
        "/*"
      shell fontCountCheck(FantasqueSansMonoTrueTypeDir, "ttf",
        FantasqueSansMonoFaceCount)
      shell fontCountCheck(FantasqueSansMonoOpenTypeDir, "otf",
        FantasqueSansMonoFaceCount)

  runtimeDeps:
    discard
