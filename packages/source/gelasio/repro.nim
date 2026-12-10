## Gelasio, a serif face metric-compatible with Microsoft Georgia.
##
## Gelasio has the same glyph widths as Georgia in its Regular and Bold
## weights (Medium and SemiBold were added later), so a document set in
## Georgia keeps its line and page breaks when Gelasio stands in for it. The
## fontconfig snippet beside this recipe makes the substitution:
## `fc-match Georgia` answers Gelasio. Recent fontconfig releases carry the
## same pair in their own `30-metric-aliases.conf`; the snippet keeps the
## substitution with an older fontconfig and with a configuration that
## leaves that file out.
##
## Upstream (https://github.com/SorkinType/Gelasio) publishes no release
## archives and no tags; its built TTFs (font version 1.008, January 2024)
## live in the repository as individual files. GitHub's archive of a commit
## would hold them in one tarball (nixpkgs builds 1.008 that way, and the
## `dejavu-fonts` recipe pins such an archive), but GitHub archive downloads
## were refused (HTTP 403) in the sandbox where this recipe was written, so
## no digest could be taken from those bytes. The recipe instead pins TeX
## Live's `gelasio` container: the eight OTFs of the CTAN package
## (2024-04-23), font version 1.007. The fetch pins it from the frozen
## TeX Live 2025 repository (`tlnet-final`), which no longer changes. Its
## SHA-256 was computed from the bytes downloaded when this recipe was
## written, whose SHA-512 matches the `containerchecksum` that TeX Live
## publishes for it in that repository's `texlive.tlpdb`. TeX Live keeps the
## license in a separate documentation container; `OFL.txt` beside this
## recipe is that container's `doc/fonts/gelasio/OFL.txt`.
##
## The build reads `30-georgia.conf` and `OFL.txt` from the recipe directory,
## outside the declared source tree, so editing either alone may not
## invalidate a cached build.
##
## Prior art: nixpkgs `pkgs/by-name/ge/gelasio` takes a commit of the upstream
## repository and copies the eight static `fonts/ttf/*.ttf` to
## `share/fonts/truetype`; it has no options and no alias snippet. Spack,
## Debian and Fedora have no package.
##
## Verification: built in the cloud sandbox (V2).

import repro_project_dsl

const
  GelasioVersion* = "1.007"
  GelasioSourceUrl* =
    "https://ftp.math.utah.edu/pub/tex/historic/systems/texlive/2025/" &
      "tlnet-final/archive/gelasio.tar.xz"
  GelasioSourceHash* =
    "f126f2956ebd08d1f1696a173b52b2512c27a05302a241725b6fbc6c86f1c443"
  GelasioSourceRepository* = "https://github.com/SorkinType/Gelasio"
  GelasioTexLiveRevision* = "77677"
  GelasioArchiveDir* = "fonts/opentype/sorkin/gelasio"
  GelasioFontDir* = "share/fonts/opentype/gelasio"
  GelasioFontconfigSnippet* = "30-georgia.conf"
  GelasioFaces* = [
    "Gelasio-Regular.otf",
    "Gelasio-Italic.otf",
    "Gelasio-Medium.otf",
    "Gelasio-MediumItalic.otf",
    "Gelasio-SemiBold.otf",
    "Gelasio-SemiBoldItalic.otf",
    "Gelasio-Bold.otf",
    "Gelasio-BoldItalic.otf",
  ]
  GelasioNativeBuildDeps* = ["mkdir", "cp", "ln", "rm"]

const GelasioCopyFaces* = block:
  ## Copies every face in `GelasioFaces` by name, so an archive that lacks
  ## one fails the build instead of installing fewer faces.
  var command = "cp"
  for face in GelasioFaces:
    command.add " " & GelasioArchiveDir & "/" & face
  command & " $out/" & GelasioFontDir & "/"

const
  GelasioArtifact* = "gelasioFonts"
  GelasioFaceManifest* = block:
    ## Lists the installed faces, relative to `$out`, in `$out/<artifact>`:
    ## the regular file the standard provider's stage-copy publishes as
    ## the artifact, since the fonts themselves are a directory tree. It
    ## sits outside `$out/share`, so the install mirror leaves it out.
    var command = "printf '%s\\n'"
    for face in GelasioFaces:
      command.add " " & GelasioFontDir & "/" & face
    command & " > $out/" & GelasioArtifact

package gelasioSource:
  versions:
    "1.007":
      sourceRevision = "texlive-2025-r77677"
      sourceUrl = GelasioSourceUrl
      sourceRepository = GelasioSourceRepository

  fetch:
    url: GelasioSourceUrl
    sha256: GelasioSourceHash
    # A TeX Live container is a TDS tree with no top directory.
    extractStrip: 0

  nativeBuildDeps:
    "mkdir"
    "cp"
    "ln"
    "rm"

  buildDeps:
    discard

  config:
    discard

  files gelasioFonts:
    ## The eight Gelasio OTFs under `share/fonts/opentype/gelasio`, the
    ## Georgia alias under `share/fontconfig/conf.avail` (enabled from
    ## `etc/fonts/conf.d`) and the OFL text.
    build:
      shell "mkdir -p $out/share/fonts/opentype/gelasio $out/share/fontconfig/conf.avail $out/share/licenses/gelasio"
      shell GelasioCopyFaces
      shell "cp $extracted/../30-georgia.conf $out/share/fontconfig/conf.avail/30-georgia.conf"
      shell "cp $extracted/../OFL.txt $out/share/licenses/gelasio/OFL.txt"
      # The install mirror: `usr/` from `$out`, and the alias enabled in
      # `etc/fonts/conf.d` the way distributions do, as a link into
      # `conf.avail`.
      shell "rm -rf ${OUT_MIRROR}/usr ${OUT_MIRROR}/etc && mkdir -p ${OUT_MIRROR}/usr ${OUT_MIRROR}/etc/fonts/conf.d && cp -a $out/share ${OUT_MIRROR}/usr/ && ln -s ../../../usr/share/fontconfig/conf.avail/30-georgia.conf ${OUT_MIRROR}/etc/fonts/conf.d/30-georgia.conf"
      shell GelasioFaceManifest

  runtimeDeps:
    discard
