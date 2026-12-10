## LAME built from its upstream release tarball.
##
## LAME is the MP3 encoder: `libmp3lame` and the `lame` command. MP3's
## patents have expired, so it is free to ship. Music players, rippers and
## converters link `libmp3lame` to write MP3.
##
## Since 4.0 LAME decodes through `libmpg123` instead of its own bundled
## mpglib, and configure refuses to run without `libmpg123 >= 1.26.0`
## unless the decoder is turned off; so this recipe builds after `mpg123`.
## The NASM routines were removed in 4.x (SSE2 code is chosen at run time),
## so no assembler is needed.
##
## Digest: the SHA-256 SourceForge publishes for the release file
## (`best_release.json`); it matches the bytes downloaded from SourceForge,
## as do the published SHA-1 and MD5.
##
## Build status: built in the cloud sandbox (V2) -- see the commit that
## records the run; until then, read this as not built.
##
## Prior art: Nixpkgs `pkgs/by-name/la/lame/package.nix` (4.0, autotools,
## override arguments `decoderSupport`, `frontendSupport`, `mp3rtpSupport`,
## `analyzerHooksSupport`, `sndfileFileIOSupport`, `nasmSupport`,
## `cpmlSupport`, `debugSupport`) and Spack
## `repos/spack_repo/builtin/packages/lame/package.py` (3.100,
## `--enable-mp3rtp --disable-static`, no variants). The three patches
## Nixpkgs applies to 4.0 are already in 4.1. This recipe mirrors
## `decoderSupport`, `mp3rtpSupport` and `analyzerHooksSupport` with the
## Nixpkgs defaults (Spack turns mp3rtp on; Nixpkgs keeps it off, and so
## does upstream). `nasmSupport` and `cpmlSupport` are gone in 4.x;
## `sndfileFileIOSupport` waits for a libsndfile package; the frontend is
## always built because this recipe exports `lame`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LameVersion* = "4.1"
  LameSourceUrl* =
    "https://downloads.sourceforge.net/project/lame/lame/" & LameVersion &
      "/lame-" & LameVersion & ".tar.gz"
  LameSourceSha256* =
    "9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11"
  LameSourceRepository* = "https://sourceforge.net/projects/lame/"

  LameDecoderConfigKey* = "package.lameSource.decoder"
    ## Key of the `decoder` configurable in the `config:` block below.
  LameMp3rtpConfigKey* = "package.lameSource.mp3rtp"
    ## Key of the `mp3rtp` configurable in the `config:` block below.
  LameAnalyzerHooksConfigKey* = "package.lameSource.analyzerHooks"
    ## Key of the `analyzerHooks` configurable in the `config:` block below.

func enableFlag(feature: string; on: bool): string =
  (if on: "--enable-" else: "--disable-") & feature

func lameConfigureOptions*(decoder: bool = true; mp3rtp: bool = false;
                           analyzerHooks: bool = true): seq[string] =
  @[
    enableFlag("decoder", decoder),
    enableFlag("mp3rtp", mp3rtp),
    enableFlag("analyzer-hooks", analyzerHooks),
    "--enable-frontend",
    # Reads and writes files with LAME's own WAV/AIFF code, not libsndfile.
    "--with-fileio=lame",
    # The tarball ships its generated build system; never rerun autotools.
    "--disable-maintainer-mode",
    "--disable-dependency-tracking",
    "--disable-static",
  ]

proc lameDecoderRequested*(): bool =
  readConfigurable[bool](LameDecoderConfigKey)

proc lameMp3rtpRequested*(): bool =
  readConfigurable[bool](LameMp3rtpConfigKey)

proc lameAnalyzerHooksRequested*(): bool =
  readConfigurable[bool](LameAnalyzerHooksConfigKey)

package lameSource:
  versions:
    "4.1":
      sourceRevision = LameVersion
      sourceUrl = LameSourceUrl
      sourceRepository = LameSourceRepository

  fetch:
    url: LameSourceUrl
    sha256: LameSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # configure finds libmpg123 through pkg-config.
    "pkg-config"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  buildDeps:
    # The decoder (`lame --decode`, and `lame.pc`'s `Requires.private`).
    # Declared even with `decoder` off: the catalog has no conditional
    # dependency for a plain bool yet, and the default needs it.
    "mpg123 >=1.26"

  config:
    ## Decode MP3 input through libmpg123. Nixpkgs: `decoderSupport`, on.
    decoder: bool = true
    ## Also build `mp3rtp`, the RTP streaming encoder. Nixpkgs:
    ## `mp3rtpSupport`, off.
    mp3rtp: bool = false
    ## Keep the frame-analyzer hooks in the library. Nixpkgs:
    ## `analyzerHooksSupport`, on.
    analyzerHooks: bool = true

  library libmp3lame:
    ## `libmp3lame.so.0`, `include/lame/lame.h` and `lame.pc`.
    discard

  executable lame:
    discard

  build:
    setCurrentOwningPackageOverride("lameSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = lameConfigureOptions(
          lameDecoderRequested(), lameMp3rtpRequested(),
          lameAnalyzerHooksRequested()))
      discard pkg.library("libmp3lame")
      discard pkg.executable("lame")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "mpg123 >=1.26"
