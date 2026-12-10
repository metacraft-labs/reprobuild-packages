## EB Garamond, a revival of Claude Garamond's 16th-century roman and
## Robert Granjon's italic.
##
## Georg Duffner started the revival; Octavio Pardo extended it to the full
## weight range (Regular, Medium, SemiBold, Bold, ExtraBold, each with an
## italic) that Google Fonts and CTAN distribute. This recipe installs those
## ten OTFs (font version 1.001) and Duffner's `EB Garamond Initials`.
##
## Neither upstream publishes a release archive of built fonts: Duffner's last
## tag (0.016, 2014) holds FontForge sources only, and Pardo's repository
## (https://github.com/octaviopardo/EBGaramond12) has no tags. The only
## versioned archive of the built fonts is TeX Live's `ebgaramond` container,
## built from the CTAN package (2024-04-23). The fetch pins it from the frozen
## TeX Live 2025 repository (`tlnet-final`), which no longer changes. Its
## SHA-256 was computed from the bytes downloaded when this recipe was
## written, whose SHA-512 matches the `containerchecksum` that TeX Live
## publishes for it in that repository's `texlive.tlpdb`. TeX Live keeps the
## license in a separate documentation container; `OFL.txt` beside this
## recipe is that container's `doc/fonts/ebgaramond/OFL.txt`.
##
## Pardo's repository has since moved on: commit 6d9aff5 (2026-02-21, in
## master at 106a4a6) rebuilt `fonts/otf` as font version 1.002. No archive
## or tag names that build, so the recipe keeps the 1.001 pin.
##
## The build reads `OFL.txt` from the recipe directory, outside the declared
## source tree, so editing it alone may not invalidate a cached build.
##
## Prior art: nixpkgs `pkgs/by-name/eb/eb-garamond` builds Duffner's 0.016
## tag from its FontForge sources (python3 with fontforge, ttfautohint) and
## installs OTF and TTF; it has no options, and that release has no bold
## weights. Debian builds a 2023 snapshot of Duffner's repository the same
## way. Spack has no package. This recipe installs Pardo's fonts instead,
## which need no font compiler and cover every weight.
##
## Verification: built in the cloud sandbox (V2).

import repro_project_dsl

const
  EbGaramondVersion* = "1.001"
  EbGaramondSourceUrl* =
    "https://ftp.math.utah.edu/pub/tex/historic/systems/texlive/2025/" &
      "tlnet-final/archive/ebgaramond.tar.xz"
  EbGaramondSourceHash* =
    "b856cce3a5bd8efa9db549189ca194deeaadd515f7a2b479dbc20c3c57869efb"
  EbGaramondSourceRepository* = "https://github.com/octaviopardo/EBGaramond12"
  EbGaramondTexLiveRevision* = "77677"
  EbGaramondArchiveDir* = "fonts/opentype/public/ebgaramond"
  EbGaramondFontDir* = "share/fonts/opentype/eb-garamond"
  EbGaramondFaces* = [
    "EBGaramond-Regular.otf",
    "EBGaramond-Italic.otf",
    "EBGaramond-Medium.otf",
    "EBGaramond-MediumItalic.otf",
    "EBGaramond-SemiBold.otf",
    "EBGaramond-SemiBoldItalic.otf",
    "EBGaramond-Bold.otf",
    "EBGaramond-BoldItalic.otf",
    "EBGaramond-ExtraBold.otf",
    "EBGaramond-ExtraBoldItalic.otf",
    "EBGaramond-Initials.otf",
  ]
  EbGaramondNativeBuildDeps* = ["mkdir", "cp", "rm"]

const EbGaramondCopyFaces* = block:
  ## Copies every face in `EbGaramondFaces` by name, so an archive that
  ## lacks one fails the build instead of installing fewer faces.
  var command = "cp"
  for face in EbGaramondFaces:
    command.add " " & EbGaramondArchiveDir & "/" & face
  command & " $out/" & EbGaramondFontDir & "/"

const
  EbGaramondArtifact* = "ebGaramondFonts"
  EbGaramondFaceManifest* = block:
    ## Lists the installed faces, relative to `$out`, in `$out/<artifact>`:
    ## the regular file the standard provider's stage-copy publishes as
    ## the artifact, since the fonts themselves are a directory tree. It
    ## sits outside `$out/share`, so the install mirror leaves it out.
    var command = "printf '%s\\n'"
    for face in EbGaramondFaces:
      command.add " " & EbGaramondFontDir & "/" & face
    command & " > $out/" & EbGaramondArtifact

package ebGaramondSource:
  versions:
    "1.001":
      sourceRevision = "texlive-2025-r77677"
      sourceUrl = EbGaramondSourceUrl
      sourceRepository = EbGaramondSourceRepository

  fetch:
    url: EbGaramondSourceUrl
    sha256: EbGaramondSourceHash
    # A TeX Live container is a TDS tree with no top directory.
    extractStrip: 0

  nativeBuildDeps:
    "mkdir"
    "cp"
    "rm"

  buildDeps:
    discard

  config:
    discard

  files ebGaramondFonts:
    ## The eleven OTFs under `share/fonts/opentype/eb-garamond` and the OFL
    ## text.
    build:
      shell "mkdir -p $out/share/fonts/opentype/eb-garamond $out/share/licenses/eb-garamond"
      shell EbGaramondCopyFaces
      shell "cp $extracted/../OFL.txt $out/share/licenses/eb-garamond/OFL.txt"
      shell "rm -rf ${OUT_MIRROR}/usr && mkdir -p ${OUT_MIRROR}/usr && cp -a $out/share ${OUT_MIRROR}/usr/"
      shell EbGaramondFaceManifest

  runtimeDeps:
    discard
