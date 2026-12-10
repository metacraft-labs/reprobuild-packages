## Neverball and Neverputt built from upstream's 1.6.0 release.
##
## Source: `neverball-1.6.0.tar.gz` from neverball.org (it redirects to
## icculus.org). Upstream publishes no checksum, so the SHA-256 is computed
## from the bytes downloaded on 2026-12-10. It matches the hash Nixpkgs pins
## for the same file.
## Verification: not built. The SDL2 API (sdl2-compat) and SDL2_ttf are not
## yet in this catalog, so the game cannot link here.
##
## Build: upstream's own Makefile; there is no configure step. A release
## build (`-O2 -DNDEBUG`) makes `neverball`, `neverputt` and the map compiler
## `mapc`. `mapc` then compiles every level (`data/**/*.map` to `.sol`), and
## gettext builds the translations and the `.desktop` files. The Makefile has
## no install rule, so the recipe appends one. It installs what Nixpkgs
## installs: the three programs in `bin/`, and `data/` and `locale/` in
## `share/neverball/`. `DATADIR` and `LOCALEDIR` point the programs there.
## Changes to upstream:
##
## * `share/text.h` declares `text_input` `extern`, the change upstream made
##   in commit a42492b8 ("fix build failure against gcc-10"). Nixpkgs applies
##   that commit as a patch. GCC 10 and later otherwise reject the duplicate
##   definition.
## * The compiler and linker flags for SDL2, SDL2_ttf and libpng come from
##   `pkg-config` instead of `sdl2-config` and `libpng-config`. Each library
##   in this catalog has its own prefix, and SDL2_ttf's header sits in its
##   own `include/SDL2`, which `sdl2-config` does not name.
##
## Nixpkgs also links `-lX11 -lgcc_s` after `-lvorbisfile` and gives the
## build a writable `HOME`. Neither is mirrored here. Neverball calls no Xlib
## function, and libGL's own libraries come from its DT_NEEDED entries.
## `mapc` sets its write directory to the level's own directory and reads
## nothing under `HOME`.
##
## Prior art: Nixpkgs `pkgs/by-name/ne/neverball/package.nix` (the same
## dependency set: SDL2, SDL2_ttf, libGL, libpng, libjpeg, libvorbis,
## gettext, physfs, libX11). Spack has no neverball package. Neither exposes
## an option, so this recipe declares none.
##
## License: GPL-2.0-or-later (`LICENSE.md`). The bundled DejaVu font has its
## own license, the WenQuanYi font is Apache-2.0 or GPL-3.0, and
## `share/fs_jpg.c` derives from libjpeg; the texts are in `doc/legal/`.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NeverballVersion* = "1.6.0"
  NeverballSourceUrl* =
    "https://neverball.org/neverball-" & NeverballVersion & ".tar.gz"
  NeverballSourceHash* =
    "73fe63cca4f96e2d355480d03bc0b2904e83a0abdf65fe8c52db5cc3cca88fa0"
  NeverballSourceRepository* = "https://github.com/Neverball/neverball"
  NeverballShareDir* = "/usr/share/neverball"
  NeverballMakeVars* = [
    "DATADIR=" & NeverballShareDir & "/data",
    "LOCALEDIR=" & NeverballShareDir & "/locale",
  ]
  NeverballInstallTarget* = "repro_install"
  NeverballInstallRules* = [
    "",
    ".PHONY: " & NeverballInstallTarget,
    NeverballInstallTarget & ":",
    "\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)" & NeverballShareDir,
    "\tcp neverball neverputt mapc $(DESTDIR)/usr/bin/",
    "\tcp -R data locale $(DESTDIR)" & NeverballShareDir & "/",
  ]
  NeverballNativeBuildDeps* = [
    "gcc >=11",
    "make >=4",
    "pkg-config",
    "gettext",
    "sed",
    "grep",
    "find",
    "coreutils",
    "mkdir",
    "cp",
  ]
  NeverballBuildDeps* = [
    "sdl2-compat >=2.30",
    "sdl2-ttf >=2.0.15",
    "libglvnd",
    "libpng >=1.6",
    "libjpeg",
    "libvorbis",
    "physfs >=3.0",
  ]

func shellQuoted(text: string): string =
  "'" & text.replace("'", "'\\''") & "'"

func appendMakefileCommand*(lines: openArray[string]; path: string): string =
  ## A shell command that appends `lines` to the Makefile at `path`. Each
  ## line is quoted on its own, so `$(DESTDIR)` reaches make unexpanded.
  result = "printf '%s\\n'"
  for line in lines:
    result.add(" " & shellQuoted(line))
  result.add(" >> " & path)

const
  NeverballSrcPatches* = [
    # Upstream a42492b8: a header that defines `text_input` breaks the link
    # under GCC 10's -fno-common.
    "sed -i 's/^char text_input\\[MAXSTR\\];/extern char text_input[MAXSTR];/' " &
      "src/share/text.h",
    # Each library's flags from pkg-config; see the header.
    "sed -i" &
      " -e 's/sdl2-config --cflags/pkg-config --cflags sdl2 SDL2_ttf/'" &
      " -e 's/sdl2-config --libs/pkg-config --libs sdl2/'" &
      " -e 's/libpng-config --cflags/pkg-config --cflags libpng/'" &
      " -e 's/libpng-config --libs/pkg-config --libs libpng/'" &
      " src/Makefile",
    appendMakefileCommand(NeverballInstallRules, "src/Makefile"),
  ]

package neverballSource:
  versions:
    "1.6.0":
      sourceRevision = NeverballVersion
      sourceUrl = NeverballSourceUrl
      sourceRepository = NeverballSourceRepository

  fetch:
    url: NeverballSourceUrl
    sha256: NeverballSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make >=4"
    "pkg-config"
    ## `msgfmt` for the translations; `msgattrib` and `msggrep` for the
    ## translated `.desktop` files.
    "gettext"
    ## The source patches, and the `.desktop` translation script.
    "sed"
    "grep"
    ## The Makefile lists the levels with `find data -name '*.map'`.
    "find"
    ## `head`, `uname`, `basename` and `tail` in the Makefile and scripts.
    "coreutils"
    ## The appended install rule.
    "mkdir"
    "cp"

  buildDeps:
    ## Video, input and audio. Upstream targets the SDL2 API, which
    ## sdl2-compat provides on top of SDL3.
    "sdl2-compat >=2.30"
    ## Text rendering (`-lSDL2_ttf`).
    "sdl2-ttf >=2.0.15"
    ## `-lGL` and the OpenGL headers.
    "libglvnd"
    ## Textures and screenshots.
    "libpng >=1.6"
    "libjpeg"
    ## Music and sound effects (`-lvorbisfile`).
    "libvorbis"
    ## The virtual file system Neverball and `mapc` read the data through.
    "physfs >=3.0"

  config:
    discard

  executable neverball:
    ## The game. It reads its levels from `share/neverball/data`.
    discard

  executable neverputt:
    ## The mini-golf game, on the same engine and data.
    discard

  executable mapc:
    ## The map compiler: turns a `.map` level into the `.sol` both games
    ## load.
    discard

  build:
    setCurrentOwningPackageOverride("neverballSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @NeverballMakeVars,
        skipConfigure = true,
        installTarget = NeverballInstallTarget,
        srcPatches = @NeverballSrcPatches)
      discard pkg.executable("neverball")
      discard pkg.executable("neverputt")
      discard pkg.executable("mapc")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
