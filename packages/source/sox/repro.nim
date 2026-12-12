## sox built from the sox_ng source release.
##
## SoX converts audio between formats and applies effects; `soxi` reports
## an audio file's format, rate, channels, duration and comments. The last
## SoX release, 14.4.2, dates from 2015 and needs patches for current
## compilers and for its many open CVEs. sox_ng is the maintained
## continuation of SoX (the source Fedora and Arch build their `sox` from,
## and Nixpkgs packages as `sox_ng`); this recipe builds it.
##
## ## Source and digest
##
## sox_ng's own release tarball, `sox_ng-14.9.0.1.tar.gz`, from the release
## assets of tag `sox_ng-14.9.0.1` on Codeberg. The SHA-256 below is the one
## upstream publishes in that release's notes; the bytes downloaded from the
## URL on 2026-12-10 match it. Unlike Codeberg's archive of the tag, the
## release tarball ships a generated `configure`.
##
## ## Build shape
##
## Plain autotools, out of tree. `--enable-replace` installs the classic
## names next to sox_ng's own: `sox`, `soxi`, `play` and `rec` link to
## `sox_ng`, and `libsox.so`, `sox.h` and `sox.pc` to `libsox_ng.so.5`,
## `sox_ng.h` and `sox_ng.pc`. configure probes for every optional format
## with plain header and library checks, so each format this recipe does not
## build is named with `--without-<format>`, and the cache variables below
## keep the bundled GSM, LPC-10, Dolby B and EBU R128 code from being swapped
## for a host copy. OpenMP is off, so the tools do not need libgomp, and
## so are the paths that run a host `ffmpeg` (for formats sox_ng cannot
## read) or load LADSPA plugins at run time.
##
## ## Options
##
## Mirrored from Nixpkgs' `sox_ng`, with its defaults:
##
## * `alsa` (Nixpkgs `enableAlsa`, on): the ALSA audio device, through
##   alsa-lib.
## * `oggVorbis` (Nixpkgs `enableLibogg`, on): Ogg Vorbis, through libogg and
##   libvorbis.
## * `png` (Nixpkgs `enablePNG`, on): the `spectrogram` effect, which writes
##   PNG through libpng (and zlib).
##
## Nixpkgs' `enableReplace` is fixed on, because this identity's `sox` and
## `soxi` executables are the replaced names. Its remaining switches
## (`enableAMR`, `enableFLAC`, `enableFFTW`, `enableLadspa`, `enableLame`,
## `enableLibao`, `enableLibid3tag`, `enableLibmad`, `enableLibpulseaudio`,
## `enableLibsndfile`, `enableOpusfile`, `enableSpeex`, `enableTwolame`,
## `enableWavpack`) are not offered: their formats are built off, FLAC and the
## MP3 libraries (mad, LAME, TwoLAME) among them. Spack's `sox` (14.4.2) has
## one variant, `mp3`, default off, which matches. The dependency blocks are
## fixed when the recipe is compiled, so turning an option off leaves its
## libraries declared but unused.
##
## ## Verification
##
## Not built: the recipe's contract test checks its declarations only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SoxVersion* = "14.9.0.1"
    ## The sox_ng release.
  SoxSourceUrl* =
    "https://codeberg.org/sox_ng/sox_ng/releases/download/sox_ng-" &
      SoxVersion & "/sox_ng-" & SoxVersion & ".tar.gz"
  SoxSourceHash* =
    "0e17171b4a4963f431419c234ea81612bb4c5d2d44d934954abc0e4498d8863b"
  SoxSourceRepository* = "https://codeberg.org/sox_ng/sox_ng"
  SoxAlsaConfigKey* = "package.soxSource.alsa"
  SoxOggVorbisConfigKey* = "package.soxSource.oggVorbis"
  SoxPngConfigKey* = "package.soxSource.png"
  SoxFixedConfigureOptions* = [
    "--enable-replace",
    "--disable-static",
    "--disable-openmp",
    "--without-libltdl",
    "--without-ladspa",
    "--without-ffmpeg",
    "--without-magic",
    "--without-fftw",
    "--without-speexdsp",
    "--without-flac",
    "--without-mp3",
    "--without-mad",
    "--without-lame",
    "--without-twolame",
    "--without-id3tag",
    "--without-opus",
    "--without-sndfile",
    "--without-wavpack",
    "--without-amrnb",
    "--without-amrwb",
    "--without-ao",
    "--without-pulseaudio",
    "--without-sndio",
    "--without-oss",
    "--without-coreaudio",
    "--without-sunaudio",
    "--without-waveaudio",
    # Use the bundled GSM, LPC-10, Dolby B and EBU R128 code even when the
    # host has those libraries.
    "ac_cv_header_gsm_gsm_h=no",
    "ac_cv_header_gsm_h=no",
    "ac_cv_lib_gsm_gsm_create=no",
    "ac_cv_header_lpc10_h=no",
    "ac_cv_lib_lpc10_create_lpc10_encoder_state=no",
    "ac_cv_header_dolbyb_h=no",
    "ac_cv_header_ebur128_h=no",
  ]
  SoxNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  SoxBuildDeps* = [
    "alsa-lib >=1.0",
    "libogg >=1.3",
    "libvorbis >=1.3",
    "libpng >=1.6",
    "zlib >=1.2",
  ]

func soxConfigureOptions*(alsa: bool = true; oggVorbis: bool = true;
                          png: bool = true): seq[string] =
  ## The configure options for the given option values. Each optional
  ## format is asked for with `--with-<format>`, which makes a missing
  ## library a configure error instead of a quietly smaller build.
  result = @SoxFixedConfigureOptions
  result.add(if alsa: "--with-alsa" else: "--without-alsa")
  result.add(if oggVorbis: "--with-oggvorbis" else: "--without-oggvorbis")
  result.add(if png: "--with-png" else: "--without-png")

proc soxRequestedConfigureOptions*(): seq[string] =
  ## The configure options for this build's `config:` values.
  soxConfigureOptions(
    alsa = readConfigurable[bool](SoxAlsaConfigKey),
    oggVorbis = readConfigurable[bool](SoxOggVorbisConfigKey),
    png = readConfigurable[bool](SoxPngConfigKey))

package soxSource:
  versions:
    "14.9.0.1":
      sourceRevision = "sox_ng-" & SoxVersion
      sourceUrl = SoxSourceUrl
      sourceRepository = SoxSourceRepository

  fetch:
    url: SoxSourceUrl
    sha256: SoxSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## configure and config.status invoke these tools.
    "awk"
    "cmp"
    "diff"
    ## The release tarball ships a generated `configure`; nothing is
    ## regenerated.
    "make"
    "gcc >=11"
    ## Called by configure's pkg.m4 checks.
    "pkg-config"

  buildDeps:
    ## The `alsa` device driver.
    "alsa-lib >=1.0"
    ## The `vorbis` format links libogg, libvorbis, libvorbisfile and
    ## libvorbisenc.
    "libogg >=1.3"
    "libvorbis >=1.3"
    ## The `spectrogram` effect; configure links `-lpng -lz`.
    "libpng >=1.6"
    "zlib >=1.2"

  config:
    ## The ALSA audio device (`-t alsa`, and the default for `play` and
    ## `rec`). On by default, as in Nixpkgs.
    alsa: bool = true
    ## The Ogg Vorbis format. On by default, as in Nixpkgs.
    oggVorbis: bool = true
    ## The PNG output of the `spectrogram` effect. On by default, as in
    ## Nixpkgs.
    png: bool = true

  executable sox:
    ## `sox`, installed as a link to `sox_ng`.
    discard

  executable soxi:
    ## `soxi`, installed as a link to `sox_ng`.
    discard

  library libSoxNg:
    ## `libsox_ng.so.5`, with `sox_ng.h`, `sox.h`, `sox_ng.pc` and `sox.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("soxSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = soxRequestedConfigureOptions())
      discard pkg.executable("sox")
      discard pkg.executable("soxi")
      discard pkg.library("libSoxNg")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "alsa-lib >=1.0"
    "libogg >=1.3"
    "libvorbis >=1.3"
    "libpng >=1.6"
    "zlib >=1.2"
