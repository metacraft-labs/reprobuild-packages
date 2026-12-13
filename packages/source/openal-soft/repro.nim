## OpenAL Soft built from its upstream release.
##
## OpenAL Soft implements the OpenAL 3D audio API (positional sources,
## effects, HRTF) on top of the system's sound backends. KDE Games' shared
## library libkdegames plays its sound effects through it.
##
## Source: upstream's release archive `openal-soft-1.25.2.tar.bz2` from
## openal-soft.org. Upstream publishes no checksum or signature beside it
## (`.asc`, `.sig` and `.sha256` all answer 404) and its `1.25.2` tag
## (commit b2c48f77) is not signed. The SHA-256 below is that of the archive
## downloaded on 2026-12-13; its extracted tree is identical, file for file,
## to a checkout of the `1.25.2` tag.
##
## License: LGPL-2.0-or-later (`COPYING`, and "or (at your option) any later
## version" in the source headers). The bundled fmt 11.2.0 and Microsoft GSL
## are MIT, the modified PFFFT is BSD-style (`LICENSE-pffft`).
##
## Verification: built from this recipe with `repro build` on Linux x86_64
## (path-provisioned host tools: GCC 13.3, CMake 3.28.3, Ninja 1.11.1; the
## catalog's alsa-lib built from source). `tests/verify_openal.py` then
## rendered a tone through OpenAL Soft's loopback device from a C program
## compiled against the install, both by hand and through CMake's FindOpenAL,
## found `libopenal.so.1` and `libasound.so.2` loaded from the catalog's
## builds and no host header or library in the CMake cache, and saw the
## compile, the link and `find_package(OpenAL)` fail with the header, the
## library or the prefix withheld. `openal-info` lists the ALSA backend's
## devices. The contract tests check the fetch, the dependency and the
## configure options.
##
## Build: upstream's CMake project, as the catalog's other CMake libraries are
## built (Ninja, a release build, `lib/` for the library). Backends are linked
## rather than dlopen()ed by soname (`ALSOFT_DLOPEN=OFF`, as Nixpkgs), so each
## one is a DT_NEEDED entry that resolves to the catalog's build, and the data
## directory is searched under the install prefix
## (`ALSOFT_SEARCH_INSTALL_DATADIR=ON`, as Nixpkgs). Every backend is named ON
## or OFF, and the ALSA backend, when on, is also required
## (`ALSOFT_REQUIRE_ALSA`), so configure fails instead of quietly dropping it.
## `CMAKE_IGNORE_PREFIX_PATH` keeps the bundled Find modules out of the host's
## `/usr`, so a host ALSA can never stand in for the catalog's. `openal-info`
## is built and installed (upstream's default, as Nixpkgs). Not built: the Qt
## alsoft-config GUI, the examples, upstream's tests (their configure step
## clones googletest from GitHub), C++20 modules (upstream turns them on only
## for CMake 3.28+, Ninja and GCC 15+ or Clang 17+, so the build would change
## with the compiler) and the git version stamp. libmysofa (`makemhr`),
## libsndfile (`uhjdecoder`, `uhjencoder`), SDL3 (the examples), FFmpeg and
## git are never probed, so a host copy cannot change what is built.
##
## Backends ON: ALSA (the catalog's alsa-lib) and the WAVE file writer. OFF
## where Nixpkgs has them on: PulseAudio and PipeWire, and RTKit (D-Bus).
## PulseAudio and PipeWire servers both serve ALSA clients, so programs play
## through either; the native backends would add the catalog's `pulseaudio`
## (glib2, libsndfile) and `pipewire` (dbus and systemd) closures, and RTKit
## the dbus closure, which needs systemd. The catalog cannot yet make a
## dependency follow a configurable, so an option for them would add those
## closures to every build, on or off. Open for the catalog's owners. OFF as
## the catalog has no recipe: JACK and PortAudio. OFF on Linux: OSS (its probe
## reads the host's `/usr/include`), sndio, Solaris, CoreAudio, OpenSL, Oboe
## and the SDL2 and SDL3 backends (upstream's defaults for SDL).
##
## A consumer finds this build rather than the host's OpenAL through the
## dependency's prefix: CMake's FindOpenAL (libkdegames' `find_package(OpenAL)`)
## searches `CMAKE_PREFIX_PATH` for `AL/al.h` and `libopenal`, and with
## `CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt` it cannot settle on the
## host's copy instead. `tests/verify_openal.py` checks exactly that.
##
## Prior art: Nixpkgs `pkgs/by-name/op/openal-soft/package.nix` (1.24.3,
## `ALSOFT_DLOPEN=OFF`, `ALSOFT_SEARCH_INSTALL_DATADIR=ON`, with alsa-lib,
## dbus, pipewire and libpulseaudio) and Spack
## `repos/spack_repo/builtin/packages/openal_soft/package.py` in
## spack/spack-packages (1.23.1, the `alsa` variant setting
## `ALSOFT_REQUIRE_ALSA`). Option mirrored: `alsa`, with Nixpkgs' default on
## Linux (true); Spack's variant defaults to false, which would leave Linux
## with no playback backend at all. Nixpkgs' `dbusSupport`,
## `pipewireSupport` and `pulseSupport` are not mirrored, for the reason
## above. Neither applies a patch.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpenalSoftVersion* = "1.25.2"
  OpenalSoftSourceUrl* =
    "https://openal-soft.org/openal-releases/openal-soft-" &
      OpenalSoftVersion & ".tar.bz2"
  OpenalSoftSourceHash* =
    "1dbaac44e7579d5bc8847ca8db4b2e8b9fd3961041f35ee20def4958301e1089"
  OpenalSoftSourceRepository* = "https://github.com/kcat/openal-soft"
  OpenalSoftCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_LIBDIR=lib",
    "CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt",
    "ALSOFT_DLOPEN=OFF",
    "ALSOFT_SEARCH_INSTALL_DATADIR=ON",
    "ALSOFT_BACKEND_WAVE=ON",
    "ALSOFT_BACKEND_PULSEAUDIO=OFF",
    "ALSOFT_BACKEND_PIPEWIRE=OFF",
    "ALSOFT_RTKIT=OFF",
    "ALSOFT_BACKEND_JACK=OFF",
    "ALSOFT_BACKEND_PORTAUDIO=OFF",
    "ALSOFT_BACKEND_OSS=OFF",
    "ALSOFT_BACKEND_SNDIO=OFF",
    "ALSOFT_BACKEND_SOLARIS=OFF",
    "ALSOFT_BACKEND_COREAUDIO=OFF",
    "ALSOFT_BACKEND_OPENSL=OFF",
    "ALSOFT_BACKEND_OBOE=OFF",
    "ALSOFT_BACKEND_SDL2=OFF",
    "ALSOFT_BACKEND_SDL3=OFF",
    "CMAKE_DISABLE_FIND_PACKAGE_SDL3=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_MySOFA=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_SndFile=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_FFmpeg=ON",
    "CMAKE_DISABLE_FIND_PACKAGE_Git=ON",
    "ALSOFT_UTILS=ON",
    "ALSOFT_NO_CONFIG_UTIL=ON",
    "ALSOFT_EXAMPLES=OFF",
    "ALSOFT_TESTS=OFF",
    "ALSOFT_INSTALL=ON",
    "ALSOFT_INSTALL_CONFIG=ON",
    "ALSOFT_INSTALL_HRTF_DATA=ON",
    "ALSOFT_INSTALL_AMBDEC_PRESETS=ON",
    "ALSOFT_INSTALL_UTILS=ON",
    "ALSOFT_UPDATE_BUILD_VERSION=OFF",
    "ALSOFT_EAX=OFF",
    "ALSOFT_ENABLE_MODULES=OFF",
  ]
  OpenalSoftNativeBuildDeps* = [
    "cmake >=3.13",
    "ninja >=1.10",
    "gcc >=12",
  ]
  OpenalSoftBuildDeps* = [
    "alsa-lib",
  ]
  OpenalSoftRuntimeDeps* = [
    "alsa-lib",
  ]

proc openalSoftBackendOptions*(alsa: bool): seq[string] =
  ## The ALSA backend is both enabled and required, or neither.
  let value = if alsa: "ON" else: "OFF"
  @["ALSOFT_BACKEND_ALSA=" & value, "ALSOFT_REQUIRE_ALSA=" & value]

package openalSoftSource:
  versions:
    "1.25.2":
      sourceRevision = OpenalSoftVersion
      sourceUrl = OpenalSoftSourceUrl
      sourceRepository = OpenalSoftSourceRepository

  fetch:
    url: OpenalSoftSourceUrl
    sha256: OpenalSoftSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `cmake_minimum_required(VERSION 3.13...3.31)`.
    "cmake >=3.13"
    "ninja >=1.10"
    ## C++20 and C17; upstream's CI builds with GCC 12 at the oldest.
    "gcc >=12"

  buildDeps:
    ## The ALSA backend's headers and `libasound`. Declared whatever `alsa`
    ## says: a dependency cannot follow a configurable yet.
    "alsa-lib"

  config:
    ## Nixpkgs `alsaSupport` (Spack variant `alsa`): the ALSA backend,
    ## required when on.
    alsa: bool = true

  library openal:
    ## `libopenal.so.1`, with the `AL/` headers, `openal.pc` and the
    ## `OpenAL` CMake package; `openal-info`, the default HRTF data, the
    ## ambisonic decoder presets and `alsoftrc.sample` come with it.
    discard

  build:
    setCurrentOwningPackageOverride("openalSoftSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @OpenalSoftCmakeOptions & openalSoftBackendOptions(
          readConfigurable[bool]("package.openalSoftSource.alsa")))
      discard pkg.library("openal")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## `libopenal.so.1` links `libasound.so.2`.
    "alsa-lib"
