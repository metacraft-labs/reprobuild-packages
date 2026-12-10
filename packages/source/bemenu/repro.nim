## bemenu, the dmenu-like menu library and launcher, from its signed upstream
## release tarball.
##
## bemenu is `libbemenu` plus the `bemenu` and `bemenu-run` clients; the
## drawing is done by renderer plugins that the library loads at run time
## from `lib/bemenu`. Wayland sessions use it in place of dmenu.
##
## The fetch pins `bemenu-0.6.23.tar.gz` from the 0.6.23 GitHub release,
## signed by upstream (`.asc` beside it). Its SHA-256 was computed over bytes
## downloaded from Fedora's source mirror, whose recorded SHA-512 they match;
## Arch records the same SHA-256 for this URL.
##
## Build status: not built.
##
## Upstream's GNU makefile, driven without a configure step. nixpkgs
## (pkgs/by-name/be/bemenu) exposes `ncursesSupport`, `waylandSupport` and
## `x11Support`, all on for Linux, and builds the `clients` target plus one
## target per renderer. This recipe offers the first two as the `curses` and
## `wayland` configurables, both on; the X11 renderer is not offered because
## it needs libXinerama, which the catalog does not have yet. The selected
## renderers are passed as make's `renderers` list, so `all` builds the
## clients and exactly those plugins; `install` still runs all three
## renderer install targets, whose `-cp` ignores the plugins not built.
## `GIT_SHA1=nogit` keeps the plugin ABI string from reading an enclosing git
## checkout, the case upstream supports for builds from the tarball. The man
## page needs scdoc, which the catalog does not have; upstream skips it then.
## `libdir=/lib` restates upstream's default. The library looks for its
## renderers in `/usr/lib/bemenu`, the directory compiled in from `PREFIX`;
## from any other location, point `BEMENU_RENDERERS` at the plugins.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BemenuVersion* = "0.6.23"
  BemenuSourceUrl* =
    "https://github.com/Cloudef/bemenu/releases/download/" & BemenuVersion &
      "/bemenu-" & BemenuVersion & ".tar.gz"
  BemenuSourceHash* =
    "7cd336fb827b50a12c398a5daf6d2e6a07e291217116e725e7f1e021d9e0cdd9"
  BemenuSourceRepository* = "https://github.com/Cloudef/bemenu"
  BemenuCursesConfigKey* = "package.bemenuSource.curses"
    ## The key of the `curses` configurable.
  BemenuWaylandConfigKey* = "package.bemenuSource.wayland"
    ## The key of the `wayland` configurable.
  BemenuNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "wayland-scanner",
  ]
  BemenuBuildDeps* = [
    "ncurses >=6.0",
    "cairo",
    "pango",
    "libxkbcommon",
    "wayland",
    "wayland-protocols",
  ]
  BemenuRuntimeDeps* = [
    "ncurses >=6.0",
    "cairo",
    "pango",
    "libxkbcommon",
    "wayland",
  ]

func bemenuRenderers*(withCurses: bool = true;
                      withWayland: bool = true): seq[string] =
  ## The renderer plugins a build with these renderers produces.
  if withCurses:
    result.add("bemenu-renderer-curses.so")
  if withWayland:
    result.add("bemenu-renderer-wayland.so")

func bemenuMakeVars*(withCurses: bool = true;
                     withWayland: bool = true): seq[string] =
  ## The make variables for a build with these renderers.
  @[
    "PREFIX=/usr",
    "libdir=/lib",
    "GIT_SHA1=nogit",
    "renderers=" & bemenuRenderers(withCurses, withWayland).join(" "),
  ]

proc bemenuCursesRequested*(): bool =
  ## The `curses` configurable, `true` unless overridden.
  readConfigurable[bool](BemenuCursesConfigKey)

proc bemenuWaylandRequested*(): bool =
  ## The `wayland` configurable, `true` unless overridden.
  readConfigurable[bool](BemenuWaylandConfigKey)

package bemenuSource:
  versions:
    "0.6.23":
      sourceRevision = BemenuVersion
      sourceUrl = BemenuSourceUrl
      sourceRepository = BemenuSourceRepository

  fetch:
    url: BemenuSourceUrl
    sha256: BemenuSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The makefile reads every library's flags through pkg-config.
    "pkg-config"
    ## Writes `bemenu.pc`.
    "sed"
    ## Generates the Wayland renderer's protocol glue.
    "wayland-scanner"

  buildDeps:
    ## ncursesw, for the curses renderer.
    "ncurses >=6.0"
    ## cairo, pango, pangocairo, xkbcommon, wayland-client and
    ## wayland-protocols, for the Wayland renderer.
    "cairo"
    "pango"
    "libxkbcommon"
    "wayland"
    "wayland-protocols"

  config:
    ## Build the curses (terminal) renderer.
    curses: bool = true
    ## Build the Wayland renderer.
    wayland: bool = true

  executable bemenu:
    ## `bin/bemenu`, `bin/bemenu-run`, `libbemenu.so`, `bemenu.h`,
    ## `bemenu.pc` and the selected renderers under `lib/bemenu`.
    discard

  build:
    setCurrentOwningPackageOverride("bemenuSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = bemenuMakeVars(
          bemenuCursesRequested(), bemenuWaylandRequested()),
        skipConfigure = true)
      discard pkg.executable("bemenu")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "cairo"
    "pango"
    "libxkbcommon"
    "wayland"
