## OpenAL Soft built from its upstream release.
##
## OpenAL Soft implements the OpenAL 3D audio API (positional sources,
## effects, HRTF) on top of the system's sound backends. KDE Games' shared
## library libkdegames plays its sound effects through it.
##
## Source: upstream's release archive `openal-soft-1.25.2.tar.bz2` from
## openal-soft.org. Upstream publishes no checksum or signature and tags its
## releases without signing them. The SHA-256 below is that of the archive
## downloaded on 2026-12-11. FreeBSD's `audio/openal-soft` distinfo (SHA-256
## and size), Gentoo's `media-libs/openal` Manifest (SHA-512, BLAKE2B and
## size) and Homebrew's formula record the same file, and the extracted tree
## is identical to upstream's `1.25.2` git tag.
##
## License: LGPL-2.0-or-later (the bundled fmt is MIT, PFFFT BSD-like).
## Verification: built from this recipe with `repro build` (path-provisioned
## tools, the catalog's alsa-lib built from source). `tests/verify_openal.py`
## then compiled a C program against the install, rendered a tone through
## OpenAL Soft's loopback device, and found `libopenal.so.1` and
## `libasound.so.2` loaded from the catalog's builds and no host header or
## library in the CMake cache; with `AL/al.h` or `libopenal.so` withheld, the
## compile or the link failed. The contract tests check the fetch, the
## dependency and the configure options.
##
## Build: upstream's CMake project, Ninja, a release build, `lib/` for the
## library. Backends are linked rather than dlopen()ed by soname
## (`ALSOFT_DLOPEN=OFF`, as Nixpkgs), so each one is a DT_NEEDED entry that
## resolves to the catalog's build. The install prefix is not compiled into
## the library (`ALSOFT_SEARCH_INSTALL_DATADIR=OFF`, upstream's default): here
## it is the build tree's, so HRTF data is found through the XDG default
## `/usr/share` of the composed system instead. Every
## backend is named ON or OFF, and each enabled one is also required
## (`ALSOFT_REQUIRE_*`), so configure fails instead of quietly dropping it.
## `CMAKE_IGNORE_PREFIX_PATH` keeps the bundled Find modules out of the
## host's `/usr`, so a host ALSA can never stand in for the catalog's.
## `openal-info` is installed (`ALSOFT_UTILS`, as upstream and Nixpkgs);
## the Qt alsoft-config GUI, the examples, the tests (which download
## googletest), C++20 modules and the git version stamp are not built, and
## libmysofa, libsndfile and SDL3 are never probed.
##
## Backends ON: ALSA (alsa-lib) and the WAVE file writer. OFF where Nixpkgs
## has them on: PulseAudio and PipeWire (PulseAudio and PipeWire servers both
## serve ALSA clients; the native backends would add the `pulseaudio` closure
## and the `pipewire` closure, which needs systemd) and RTKit (needs D-Bus,
## whose catalog recipe needs systemd). Open for the catalog's owners. OFF as
## the catalog has no recipe: JACK and PortAudio. OFF on Linux: OSS (its
## probe adds the host's `/usr/include`), sndio, Solaris, CoreAudio, OpenSL
## and Oboe.
##
## A consumer pins this build rather than the host's OpenAL with
## `OpenAL_ROOT=<this install's usr>` (CMake's FindOpenAL searches it
## first), `CMAKE_REQUIRE_FIND_PACKAGE_OpenAL=ON` and
## `CMAKE_IGNORE_PREFIX_PATH=/;/usr;/usr/local;/opt`: configure then fails
## with "Could NOT find OpenAL" instead of falling back to the host.
##
## Prior art: Nixpkgs `pkgs/by-name/op/openal-soft/package.nix` (1.24.3,
## `ALSOFT_DLOPEN=OFF`, `ALSOFT_SEARCH_INSTALL_DATADIR=ON`, with alsa-lib,
## dbus, pipewire and libpulseaudio) and Spack
## `repos/spack_repo/builtin/packages/openal_soft/package.py` (1.23.1, the
## `alsa` variant setting `ALSOFT_REQUIRE_ALSA`). Option mirrored: `alsa`,
## with Nixpkgs' default on Linux (true); Spack's variant defaults to false,
## which would leave Linux without a sound backend. Nixpkgs' `dbusSupport`,
## `pipewireSupport` and `pulseSupport` are not mirrored: their dependencies
## are not declared (see above). Neither applies patches.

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
    "ALSOFT_SEARCH_INSTALL_DATADIR=OFF",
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
    "cmake >=3.23",
    "ninja >=1.10",
    "gcc >=12",
  ]

proc openalSoftBackendOptions*(alsa: bool): seq[string] =
  ## ALSA is both enabled and required, or neither.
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
    "cmake >=3.23"
    "ninja >=1.10"
    ## C++20 and C17; upstream's oldest tested compiler is GCC 12.
    "gcc >=12"

  buildDeps:
    "alsa-lib"

  config:
    ## Nixpkgs `alsaSupport` (Spack variant `alsa`): the ALSA backend,
    ## required when on.
    alsa: bool = true

  library openal:
    ## `libopenal.so.1`, with the `AL/` headers, `openal.pc` and the
    ## `OpenAL` CMake package; `openal-info`, the default HRTF and the
    ## ambisonic decoder presets come with it.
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
    "alsa-lib"
