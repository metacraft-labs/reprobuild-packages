## Hack 3.003, installed from upstream's release archive.
##
## Source Foundry publishes the release's desktop fonts as a TrueType archive
## in two containers; this recipe takes the tarball
## (`Hack-v3.003-ttf.tar.xz`), which the fetch extracts directly: four static
## TrueType files (Regular, Italic, Bold, Bold Italic), all the `Hack`
## family. Nothing is compiled: the recipe places the files under
## `usr/share/fonts/truetype/hack`. Font caches are left to the system's
## fontconfig.
##
## Digest: computed over bytes downloaded from the GitHub release asset;
## upstream publishes no checksum file. The unpacked tarball reproduces the
## content hash Nixpkgs pins for the release's zip of the same fonts
## (`sha256-SxF4kYp9aL/9L9EUniquFadzWt/+PcvhUQOIOvCrFRM=`).
## Not built.
##
## Prior art: Nixpkgs `pkgs/by-name/ha/hack-font` fetches the zip and installs
## the four files under `share/fonts/truetype`, with no override arguments.
## This recipe takes the tarball of the same files so that the fetch can
## extract it. Spack has no package for it. Upstream's `LICENSE.md` licenses
## the fonts under MIT terms plus the Bitstream Vera License.

import repro_project_dsl

const
  HackFontVersion* = "3.003"
  HackFontUrl* =
    "https://github.com/source-foundry/Hack/releases/download/v3.003/Hack-v3.003-ttf.tar.xz"
  HackFontSha256* =
    "d9ed5d0a07525c7e7bd587b4364e4bc41021dd668658d09864453d9bb374a78d"
  HackFontDir* = "usr/share/fonts/truetype/hack"

func hackFontInstallCommand*(): string =
  ## The shell that places the extracted fonts. The tarball's members are
  ## `./Hack-*.ttf`, so the default ``extractStrip`` of 1 leaves them at the
  ## top of ``$extracted``.
  "rm -rf $out/usr && mkdir -p $out/" & HackFontDir &
    " && cp $extracted/*.ttf $out/" & HackFontDir & "/"

package hackFontSource:
  versions:
    "3.003":
      sourceRevision = "v3.003"
      sourceUrl = HackFontUrl
      sourceRepository = "https://github.com/source-foundry/Hack"

  fetch:
    url: HackFontUrl
    sha256: HackFontSha256
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "tar"
    "xz"
    "mkdir"
    "rm"
    "cp"
    "find"
    "sort"

  buildDeps:
    discard

  config:
    discard

  files hackFonts:
    ## The installed font files, one path per line relative to the install
    ## root; the fonts themselves are published through the install tree.
    build:
      shell hackFontInstallCommand()
      shell "mkdir -p $out/share && cd $out && find usr -type f | LC_ALL=C sort > share/hackFonts && test -s share/hackFonts"

  runtimeDeps:
    discard
