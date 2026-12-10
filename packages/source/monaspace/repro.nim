## Monaspace, installed from upstream's release archive.
##
## Monaspace is GitHub Next's superfamily of five metric-compatible monospaced
## fonts, Neon, Argon, Xenon, Radon and Krypton, under the SIL Open Font
## License 1.1. Upstream publishes each form of the release as its own asset:
## static OpenType instances, variable fonts, "frozen" TrueType instances, Nerd
## Fonts builds and web fonts. This recipe pins the static instances,
## `monaspace-static-v1.400.zip`: 42 styles per family (seven weights, three
## widths, upright and italic), 210 OpenType files under
## `Static Fonts/Monaspace <family>/`.
##
## Digest: computed with `sha256sum` over the asset downloaded from the URL
## below on 2026-12-10; upstream publishes no checksums for its releases. The
## unpacked archive has the NAR hash nixpkgs pins for the same asset
## (`sha256-wbgCQQZuWU7A486z4cVS9mfWc+O5u+As23bVgUNevzw=`).
##
## Built in the cloud sandbox (V2): a path-mode `repro build` of this recipe
## installed the 210 fonts, byte for byte the archive's, and `fc-cache` and
## `fc-list` over the installed `share/fonts` found all five families.
##
## Prior art: nixpkgs `pkgs/by-name/mo/monaspace/package.nix` (with its
## `fonts.toml`) fetches every asset of the release separately. Its default
## package joins the static instances (under `share/fonts/opentype`), the
## frozen and the variable fonts (under `share/fonts/truetype`) and the Nerd
## Fonts builds; the web fonts are a separate attribute. It takes no override
## arguments. This recipe installs the static instances only: a recipe pins
## one archive, the static instances are the form every font consumer
## handles, and the Nerd Fonts builds are their own package in this catalog
## (`nerd-fonts-monaspace`). Spack has no package for it.
##
## The fetch keeps the zip whole (`dataFile`), because the tarball fetch kind
## extracts with tar, and the build unpacks it with `unzip`, as nixpkgs'
## `fetchzip` does, into one directory named after the package (the per-family
## directories of the archive add nothing a font consumer reads), the layout
## of the catalog's DejaVu recipe. Every file is made 0644 whatever mode the
## zip recorded, and the build fails unless the directory holds exactly the
## 210 instances.
##
## No fontconfig cache is shipped. A cache records the directories it was
## made for and their modification times, so one made at build time would be
## stale wherever the fonts are installed and would make the output differ
## from build to build; `fc-cache` rebuilds it over the installed
## `share/fonts`.

import repro_project_dsl

const
  MonaspaceVersion* = "1.400"
  MonaspaceTag* = "v" & MonaspaceVersion
  MonaspaceSourceRepository* = "https://github.com/githubnext/monaspace"
  MonaspaceSourceUrl* = MonaspaceSourceRepository & "/releases/download/" &
    MonaspaceTag & "/monaspace-static-" & MonaspaceTag & ".zip"
  MonaspaceSourceHash* =
    "ab66d71be751495f679727332a3345597943bd4d7beebca03f5cde04bf994de7"
  MonaspaceNativeBuildDeps* = ["sh", "rm", "mkdir", "unzip", "chmod"]
  MonaspaceOpenTypeDir* = "share/fonts/opentype/monaspace"
  MonaspaceFaceCount* = 210
    ## Static instances: five families, 42 styles each.
  MonaspaceFamilies* = [
    "Monaspace Argon", "Monaspace Krypton", "Monaspace Neon",
    "Monaspace Radon", "Monaspace Xenon",
  ]
    ## The family names fontconfig reports for the installed files.

func fontCountCheck(dir, ext: string; count: int): string =
  ## A `shell` step that fails the build unless `$out/<dir>` holds exactly
  ## `count` files named `*.<ext>`.
  "set -- $out/" & dir & "/*." & ext & "; test \"$#\" -eq " & $count &
    " && test -f \"$1\" || { echo 'expected " & $count & " " & ext &
    " files in " & dir & "' >&2; exit 1; }"

package monaspaceSource:
  versions:
    "1.400":
      sourceRevision = MonaspaceTag
      sourceUrl = MonaspaceSourceUrl
      sourceRepository = MonaspaceSourceRepository

  fetch:
    url: MonaspaceSourceUrl
    sha256: MonaspaceSourceHash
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
    ## `share/fonts/opentype/monaspace/`: the static OpenType instances of all
    ## five families.
    build:
      shell "rm -rf $out/share/fonts && mkdir -p $out/" & MonaspaceOpenTypeDir
      shell "unzip -q -o -j $extracted/source '*.otf' -d $out/" &
        MonaspaceOpenTypeDir
      shell "chmod 0644 $out/" & MonaspaceOpenTypeDir & "/*"
      shell fontCountCheck(MonaspaceOpenTypeDir, "otf", MonaspaceFaceCount)

  runtimeDeps:
    discard
