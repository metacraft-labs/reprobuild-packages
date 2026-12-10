## OpenTTD built from upstream's 15.3 source release.
##
## Source: `openttd-15.3-source.tar.xz` from cdn.openttd.org, the release
## tarball of tag 15.3 (commit 14ec60f2). Its SHA-256 is the one upstream
## publishes beside it (`.sha256sum` and the release's `manifest.yaml`); the
## bytes downloaded on 2026-12-10 matched. The tarball carries `.ottdrev`,
## so the version comes from it and the build needs no git.
## Verification: not built. The SDL2 API (sdl2-compat) is not yet in this
## catalog, and the GUI build cannot configure without it.
##
## Build: upstream's CMake project, as Nixpkgs builds it: a Release build
## (upstream's default is Debug), with upstream's link-time optimization, and
## the program in `bin/` instead of upstream's `games/`. Everything else keeps
## upstream's FHS layout: the data in `share/games/openttd` (where
## `openttd-opengfx` and `openttd-opensfx` install their base sets), the docs,
## the man page (`gzip -n`), the icons and the `.desktop` file. Only the game
## is built (`--target openttd`, as upstream's release build does): the unit
## test binary that `all` adds and runs is left out.
##
## Libraries: zlib, liblzma and LZO (savegames), libpng (screenshots and
## heightmaps), curl (the content service), FreeType, fontconfig, HarfBuzz
## and ICU (fonts and text layout), SDL2 (video, input and sound) and OpenGL.
## These are Nixpkgs' inputs, less FluidSynth (MIDI music) and Opus, opusfile
## and libogg (Opus sound), which this catalog does not build yet. Their
## finds are disabled, as are Allegro and Breakpad (neither in Nixpkgs'
## inputs), so a copy on the build host cannot be picked up. So is grfcodec,
## which would otherwise regenerate the bundled `.grf` files inside the
## source tree. Nothing in the build reaches the network; the content
## service and multiplayer are run-time features.
##
## Reproducibility: the binary embeds `__DATE__ __TIME__` (`src/rev.cpp.in`).
## `SOURCE_DATE_EPOCH=0` pins both, as the catalog's openssl recipe does.
##
## Run time: OpenTTD needs a graphics base set; the `openttd-opengfx` and
## `openttd-opensfx` packages are its runtime dependencies. Without a music
## set it uses its bundled silent one.
##
## Prior art: Nixpkgs `pkgs/by-name/op/openttd/package.nix`. Its options:
## `withOpenGFX` and `withOpenSFX` (default true) copy those base sets into
## the game's own output. Here each base set is its own package and always a
## runtime dependency, which is what the Nix defaults give. `withFluidSynth`
## (default true) and its `soundfont-name` are not mirrored, because FluidSynth
## is not in this catalog. `withOpenMSX` (default true) is not mirrored
## either: OpenMSX is not in this catalog. Nixpkgs' one patch (upstream
## db494a6) changes only the macOS bundle install. Spack has no OpenTTD
## package. No option is declared.
##
## License: GPL-2.0-only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  OpenttdVersion* = "15.3"
  OpenttdSourceUrl* = "https://cdn.openttd.org/openttd-releases/" &
    OpenttdVersion & "/openttd-" & OpenttdVersion & "-source.tar.xz"
  OpenttdSourceHash* =
    "5ea21eea7d59c78a42071924ac18c6bc0116088f2e96b14cfee9369175973be7"
  OpenttdSourceRepository* = "https://github.com/OpenTTD/OpenTTD"
  OpenttdCmakeOptions* = [
    "CMAKE_BUILD_TYPE=Release",
    "CMAKE_INSTALL_BINDIR=bin",
    "CMAKE_DISABLE_FIND_PACKAGE_Fluidsynth=TRUE",
    "CMAKE_DISABLE_FIND_PACKAGE_OpusFile=TRUE",
    "CMAKE_DISABLE_FIND_PACKAGE_Allegro=TRUE",
    "CMAKE_DISABLE_FIND_PACKAGE_unofficial-breakpad=TRUE",
    "CMAKE_DISABLE_FIND_PACKAGE_Grfcodec=TRUE",
  ]
  OpenttdBuildTarget* = "openttd"
  OpenttdExtraEnv* = [("SOURCE_DATE_EPOCH", "0")]
  OpenttdNativeBuildDeps* = [
    "cmake >=3.17",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "gzip",
  ]
  OpenttdBuildDeps* = [
    "zlib",
    "xz",
    "lzo",
    "libpng >=1.6",
    "curl",
    "freetype",
    "fontconfig",
    "harfbuzz",
    "icu",
    "sdl2-compat >=2.30",
    "libglvnd",
  ]
  OpenttdRuntimeDeps* = [
    "openttd-opengfx",
    "openttd-opensfx",
  ]

package openttdSource:
  versions:
    "15.3":
      sourceRevision = OpenttdVersion
      sourceUrl = OpenttdSourceUrl
      sourceRepository = OpenttdSourceRepository

  fetch:
    url: OpenttdSourceUrl
    sha256: OpenttdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## C++20 with `<source_location>`: GCC 11 or later.
    "cmake >=3.17"
    "ninja >=1.10"
    "gcc >=11"
    ## ICU, HarfBuzz and fontconfig are found through pkg-config.
    "pkg-config"
    ## The install step compresses the man page.
    "gzip"

  buildDeps:
    "zlib"
    ## liblzma.
    "xz"
    "lzo"
    "libpng >=1.6"
    "curl"
    "freetype"
    "fontconfig"
    "harfbuzz"
    "icu"
    ## The video, input and sound drivers. Upstream targets the SDL2 API,
    ## which sdl2-compat provides on top of SDL3.
    "sdl2-compat >=2.30"
    ## libOpenGL and the OpenGL headers.
    "libglvnd"

  config:
    discard

  executable openttd:
    ## The game, and with `-D` its dedicated server.
    discard

  build:
    setCurrentOwningPackageOverride("openttdSource")
    try:
      let pkg = cmake_package(
        srcDir = "./src",
        generator = "Ninja",
        cacheVars = @OpenttdCmakeOptions,
        target = OpenttdBuildTarget,
        extraEnv = @OpenttdExtraEnv)
      discard pkg.executable("openttd")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The graphics and sound base sets.
    "openttd-opengfx"
    "openttd-opensfx"
