## mpg123 built from its upstream release tarball.
##
## mpg123 is the MPEG audio (MP1/MP2/MP3) decoder library and player.
## Music players and taggers link `libmpg123` to decode MP3; `lame` links it
## for its `--decode` path. The build also yields `libout123` (audio output,
## with one dlopen'ed module per sound system under `lib/mpg123/`) and
## `libsyn123` (signal synthesis and resampling), and the `mpg123`,
## `out123`, `mpg123-id3dump` and `mpg123-strip` programs.
##
## Digest: the SHA-256 SourceForge publishes for the release file
## (`best_release.json`), which matches the bytes downloaded from
## https://www.mpg123.de/download/ and from SourceForge; the upstream GPG
## signature (`.sig`, key D021FF8ECF4BE09719D61A27231C4CBC60D5CAFE) checks
## out over the same bytes.
##
## Build status: built in the cloud sandbox (V2) -- see the commit that
## records the run; until then, read this as not built.
##
## Prior art: Nixpkgs `pkgs/by-name/mp/mpg123/package.nix` (autotools, no
## patches, `--with-audio=<jack,pulse,alsa>,dummy`, override arguments
## `withAlsa`, `withPulse`, `withJack`, `withConplay`, `libOnly`). Spack has
## no mpg123 package. This recipe mirrors `withAlsa` and `withPulse` with the
## same Linux defaults. Not mirrored: `withJack` (no JACK package in this
## catalog yet), `withConplay` (a Perl wrapper upstream does not install)
## and `libOnly` (it drops artifacts this recipe exports).

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Mpg123Version* = "1.34.1"
  Mpg123SourceUrl* =
    "https://www.mpg123.de/download/mpg123-" & Mpg123Version & ".tar.bz2"
  Mpg123SourceSha256* =
    "e96ff1978a60511fa2e23c06bcd056d81f57e2a11de7d3dcbbaca71975fcb0ad"
  Mpg123SourceRepository* = "https://sourceforge.net/projects/mpg123/"

  Mpg123WithAlsaConfigKey* = "package.mpg123Source.withAlsa"
    ## Key of the `withAlsa` configurable in the `config:` block below.
  Mpg123WithPulseConfigKey* = "package.mpg123Source.withPulse"
    ## Key of the `withPulse` configurable in the `config:` block below.

func mpg123AudioModules*(withAlsa, withPulse: bool = true): string =
  ## The `--with-audio=` list. Naming the modules makes configure fail when
  ## one of them cannot be built, instead of silently probing the host for
  ## whatever happens to be installed. `dummy` is always built.
  var modules: seq[string]
  if withPulse: modules.add("pulse")
  if withAlsa: modules.add("alsa")
  modules.add("dummy")
  modules.join(",")

func mpg123ConfigureOptions*(withAlsa, withPulse: bool = true): seq[string] =
  @[
    "--with-audio=" & mpg123AudioModules(withAlsa, withPulse),
    "--disable-dependency-tracking",
    "--disable-static",
  ]

proc mpg123WithAlsaRequested*(): bool =
  readConfigurable[bool](Mpg123WithAlsaConfigKey)

proc mpg123WithPulseRequested*(): bool =
  readConfigurable[bool](Mpg123WithPulseConfigKey)

package mpg123Source:
  versions:
    "1.34.1":
      sourceRevision = Mpg123Version
      sourceUrl = Mpg123SourceUrl
      sourceRepository = Mpg123SourceRepository

  fetch:
    url: Mpg123SourceUrl
    sha256: Mpg123SourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler (it also assembles the x86-64 `.S` decoder kernels) and the
    # release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # libpulse-simple is found through pkg-config; ALSA by a link probe.
    "pkg-config"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "bzip2"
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
    # Both are declared whether or not their configurable is on: the
    # catalog has no conditional dependency for a plain bool yet, and the
    # defaults build both output modules.
    "alsa-lib >=1.2"
    "pulseaudio >=17.0"

  config:
    ## Build the ALSA output module (`output_alsa.so`). Nixpkgs: `withAlsa`,
    ## on for Linux.
    withAlsa: bool = true
    ## Build the PulseAudio output module (`output_pulse.so`). Nixpkgs:
    ## `withPulse`, on for Linux.
    withPulse: bool = true

  library libmpg123:
    ## `libmpg123.so.0`, `mpg123.h`, `fmt123.h` and `libmpg123.pc`.
    discard

  library libout123:
    ## `libout123.so.0`, `out123.h`, `libout123.pc` and the output modules
    ## under `lib/mpg123/`.
    discard

  library libsyn123:
    ## `libsyn123.so.0`, `syn123.h` and `libsyn123.pc`.
    discard

  executable mpg123:
    discard

  executable out123:
    discard

  build:
    setCurrentOwningPackageOverride("mpg123Source")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = mpg123ConfigureOptions(
          mpg123WithAlsaRequested(), mpg123WithPulseRequested()))
      discard pkg.library("libmpg123")
      discard pkg.library("libout123")
      discard pkg.library("libsyn123")
      discard pkg.executable("mpg123")
      discard pkg.executable("out123")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "alsa-lib >=1.2"
    "pulseaudio >=17.0"
