## wtype, the xdotool-style text typer for Wayland, from its upstream tag
## archive.
##
## wtype types text and sends key presses through the compositor's
## `virtual-keyboard-unstable-v1` protocol, the Wayland stand-in for
## `xdotool type`/`xdotool key` in scripts and launcher bindings.
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive of `v0.5`. Its SHA-256 was computed over bytes
## downloaded from Alpine's distfiles mirror (the openSUSE source package
## carries the same file); Alpine's recorded SHA-512 and Void's recorded
## SHA-256 for the same upstream URL both match it.
##
## Build status: not built.
##
## Meson build, mirroring nixpkgs (pkgs/by-name/wt/wtype): meson, ninja,
## pkg-config and wayland-scanner natively, libxkbcommon and Wayland
## (`wayland-client`, `wayland-cursor`) as libraries; no options, no
## patches. wtype has no `--version` option and never prints its version;
## upstream's `meson.build` still says 0.4 and asks `git` for a `VERSION`
## define when `git` is on PATH, so the recipe declares no `git` to keep the
## build independent of an enclosing checkout. The man page is shipped
## prebuilt.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  WtypeVersion* = "0.5"
  WtypeSourceUrl* =
    "https://github.com/atx/wtype/archive/refs/tags/v" & WtypeVersion &
      ".tar.gz"
  WtypeSourceHash* =
    "684308ac8b47c510dddf4abac3aef86b4f7b8c0e165389a40608679a7a5b77ed"
  WtypeSourceRepository* = "https://github.com/atx/wtype"
  WtypeNativeBuildDeps* = [
    "meson >=0.50",
    "ninja >=1.10",
    "python3",
    "gcc >=11",
    "pkg-config",
    "wayland-scanner",
  ]
  WtypeBuildDeps* = [
    "wayland",
    "libxkbcommon",
  ]

package wtypeSource:
  versions:
    "0.5":
      sourceRevision = "v" & WtypeVersion
      sourceUrl = WtypeSourceUrl
      sourceRepository = WtypeSourceRepository

  fetch:
    url: WtypeSourceUrl
    sha256: WtypeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.50"
    "ninja >=1.10"
    ## Meson is a Python program; its tarball realization runs
    ## `meson.py` through the `python3` on PATH, and setup fails with exit
    ## 127 without one.
    "python3"
    "gcc >=11"
    ## wayland-client, wayland-cursor and xkbcommon are found through
    ## pkg-config.
    "pkg-config"
    ## Generates the virtual-keyboard protocol glue.
    "wayland-scanner"

  buildDeps:
    "wayland"
    "libxkbcommon"

  config:
    discard

  executable wtype:
    ## `bin/wtype` and its man page.
    discard

  build:
    setCurrentOwningPackageOverride("wtypeSource")
    try:
      let pkg = meson_package(srcDir = "./src", wrapMode = "nofallback")
      discard pkg.executable("wtype")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "wayland"
    "libxkbcommon"
