## SDL2_mixer built from its upstream release.
##
## SDL2_mixer mixes sound effects and decodes music (WAVE, Ogg Vorbis, FLAC,
## MIDI; MP3 is off here) for SDL 2 programs. Here it builds against `sdl2-compat`.
##
## Source: the release archive `SDL2_mixer-2.8.2.tar.gz` from libsdl.org
## (the GitHub release asset is byte-identical). Upstream publishes no
## checksum file; the archive carries detached OpenPGP signatures by Sam
## Lantinga, and both verify (DSA key 1528 635D 8053 A57F 77D1 E086 30A5 9377
## A776 3BE6 and RSA key 0900 1043 63B4 C9D4 223D E149 D913 FE7D 4B61 D39B).
## The SHA-256 below is that of the verified archive.
##
## License: zlib; the bundled Timidity MIDI synthesizer is offered under
## the GPL, the LGPL or the Artistic License (`src/codecs/timidity/README`),
## and this recipe takes it under the Artistic License; dr_flac is public
## domain.
## Verification: the contract tests check the fetch, the dependencies and the
## configure options. The SDL2 family check in
## `packages/source/sdl2-compat/tests` opens a built copy on SDL's dummy audio
## driver, initialises Ogg Vorbis and plays a WAVE sample.
##
## Built: `repro build packages/source/sdl2-mixer` with Nix-provisioned tools
## (`--tool-provisioning=nix`) and every catalog dependency from its own
## source build (`--tool-provisioning-for <dep>=from-source`), on x86_64
## Linux, 2026-12-14, exit 0. SDL2_mixer 2.8.2 against sdl2-compat and the
## catalog's libvorbis and libogg, with MP3 off.
## Output under `.repro/output/install/usr`:
## `lib/libSDL2_mixer-2.0.so.0.800.2` (SONAME `libSDL2_mixer-2.0.so.0`),
## `SDL2_mixer.pc`, `include/SDL2/SDL_mixer.h`.
## DT_NEEDED: libSDL2-2.0, libvorbisfile.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## library, shared only, without the sample programs. Ogg Vorbis is decoded
## by the catalog's libvorbis (`SDL2MIXER_VORBIS=VORBISFILE`, as Nixpkgs),
## linked rather than loaded at run time (`SDL2MIXER_DEPS_SHARED=OFF`, as
## Nixpkgs). FLAC and MIDI use the decoders bundled with SDL2_mixer
## (dr_flac, Timidity), which need no library. Upstream's
## `find_package(Vorbis REQUIRED)` fails configure when libvorbis is
## missing, `CMAKE_REQUIRE_FIND_PACKAGE_SDL2` does the same for SDL2, and
## `CMAKE_IGNORE_PREFIX_PATH` keeps CMake's `find_*` searches out of the
## host's `/usr` (not the compiler's own default paths, nor pkg-config's;
## see the sdl3 recipe).
## Upstream prefers CMake package configs; `CMAKE_FIND_PACKAGE_PREFER_CONFIG`
## is off so its own Find modules locate the catalog's autotools-built
## libvorbis and libogg.
##
## Off where Nixpkgs links a library: Opus (opusfile), MOD (libxmp),
## WavPack, Game Music Emu, FluidSynth, libFLAC and mpg123, none of which
## the catalog builds yet. FLAC still plays through the bundled dr_flac.
## Open for the catalog's owners.
##
## MP3 is off (`SDL2MIXER_MP3=OFF`): the minimp3 copy bundled with 2.8.2
## lacks upstream fixes for reads past the end of its bit buffer and a
## size overflow, and the catalog has no mpg123 to decode MP3 instead.
## The bundled dr_flac lacks upstream fixes for a crash and a hang while
## seeking (dr_flac ad07624, f143ae2, 829efb0); they are accepted here
## until SDL2_mixer 2.8.3 ships them.
##
## Prior art: Nixpkgs `pkgs/by-name/sd/SDL2_mixer/package.nix` (2.8.2,
## autotools). Spack has no SDL2_mixer package. Nixpkgs exposes only the
## autotools `sdltest` check, so this recipe declares no option.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  Sdl2MixerVersion* = "2.8.2"
  Sdl2MixerSourceUrl* =
    "https://www.libsdl.org/projects/SDL_mixer/release/SDL2_mixer-" &
      Sdl2MixerVersion & ".tar.gz"
  Sdl2MixerSourceHash* =
    "938dff531d00ace2296557a6599abe6f34599e2f34f0a4a08a397e2ccac8b8f7"
  Sdl2MixerSourceRepository* = "https://github.com/libsdl-org/SDL_mixer"
  Sdl2MixerCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "CMAKE_REQUIRE_FIND_PACKAGE_SDL2=ON",
    "CMAKE_FIND_PACKAGE_PREFER_CONFIG=OFF",
    "BUILD_SHARED_LIBS=ON",
    "SDL2MIXER_INSTALL=ON",
    "SDL2MIXER_VENDORED=OFF",
    "SDL2MIXER_DEPS_SHARED=OFF",
    "SDL2MIXER_SAMPLES=OFF",
    "SDL2MIXER_CMD=ON",
    "SDL2MIXER_WAVE=ON",
    "SDL2MIXER_VORBIS=VORBISFILE",
    "SDL2MIXER_VORBIS_VORBISFILE_SHARED=OFF",
    "SDL2MIXER_FLAC=ON",
    "SDL2MIXER_FLAC_DRFLAC=ON",
    "SDL2MIXER_FLAC_LIBFLAC=OFF",
    "SDL2MIXER_MP3=OFF",
    "SDL2MIXER_MIDI=ON",
    "SDL2MIXER_MIDI_TIMIDITY=ON",
    "SDL2MIXER_MIDI_FLUIDSYNTH=OFF",
    "SDL2MIXER_MOD=OFF",
    "SDL2MIXER_OPUS=OFF",
    "SDL2MIXER_WAVPACK=OFF",
    "SDL2MIXER_GME=OFF",
  ]
  Sdl2MixerNativeBuildDeps* = [
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=11",
  ]
  Sdl2MixerBuildDeps* = [
    "sdl2-compat >=2.30",
    "libvorbis >=1.3",
    "libogg >=1.3",
  ]

package sdl2MixerSource:
  versions:
    "2.8.2":
      sourceRevision = "release-" & Sdl2MixerVersion
      sourceUrl = Sdl2MixerSourceUrl
      sourceRepository = Sdl2MixerSourceRepository

  fetch:
    url: Sdl2MixerSourceUrl
    sha256: Sdl2MixerSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "cmake >=3.23"
    "ninja >=1.10"
    "gcc >=11"

  buildDeps:
    "sdl2-compat >=2.30"
    "libvorbis >=1.3"
    ## `vorbisfile.h` includes `ogg/ogg.h`.
    "libogg >=1.3"

  config:
    discard

  library libSDL2_mixer:
    ## `libSDL2_mixer-2.0.so.0`, with `SDL2/SDL_mixer.h`, `SDL2_mixer.pc`
    ## and the `SDL2_mixer` CMake package.
    discard

  build:
    setCurrentOwningPackageOverride("sdl2MixerSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @Sdl2MixerCmakeOptions)
      discard pkg.library("libSDL2_mixer")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "sdl2-compat >=2.30"
    "libvorbis >=1.3"
    "libogg >=1.3"
