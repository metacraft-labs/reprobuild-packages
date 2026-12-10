## game-devices-udev, udev rules for game controllers, from its upstream
## release tag.
##
## One rules file per vendor (8BitDo, Nintendo, PlayStation, Steam, Xbox
## and 21 others) and one for `/dev/uinput`. The vendor rules match the
## controllers' USB and Bluetooth device nodes and tag them `uaccess` (most
## also set `MODE="0660"` and no group), so systemd-logind or elogind gives
## the user at the active seat access to them. The uinput rule creates
## `/dev/uinput` early (`static_node=uinput`) and tags it `uaccess` as
## well: the seat's user can then create virtual input devices, as Steam
## Input and antimicrox do, which also means injecting keyboard and mouse
## events into that seat.
## None of this takes effect without the image's udev reading the rules and
## a logind applying `uaccess`; loading the `uinput` module stays with the
## image.
##
## Source: Codeberg's archive of tag `1.1` (2026-10-10). Upstream publishes
## no checksums; the SHA-256 is of the archive downloaded for this recipe
## (two downloads, identical bytes). Status: not built.
##
## Meson installs each file as `usr/lib/udev/rules.d/71-<file>`, under
## upstream's default priority. The project declares no languages, so the
## build needs no compiler. Every vendor option and the uinput rule keep
## upstream's default (on), as in nixpkgs.
##
## One difference from nixpkgs' `game-devices-udev-rules`: the PowerA rule's
## `RUN{program}` keeps upstream's `/bin/sh -c`, where nixpkgs substitutes
## its store's bash. The rule runs under the image's udev, which has
## `/bin/sh`; a store path would tie the data to one shell build.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GameDevicesUdevVersion* = "1.1"
  GameDevicesUdevSourceUrl* =
    "https://codeberg.org/fabiscafe/game-devices-udev/archive/" &
      GameDevicesUdevVersion & ".tar.gz"
  GameDevicesUdevSourceHash* =
    "56527bb4f6f33563c8879f0ba140a9baacf282bf6481b22737b04998dbe7f7af"
  GameDevicesUdevSourceRepository* =
    "https://codeberg.org/fabiscafe/game-devices-udev"
  ## Where Meson installs the rules under the install root.
  GameDevicesUdevRulesDir* = "usr/lib/udev/rules.d"
  GameDevicesUdevNativeBuildDeps* = [
    "meson >=1.0",
    "ninja >=1.10",
  ]

package gameDevicesUdevSource:
  versions:
    "1.1":
      sourceRevision = GameDevicesUdevVersion
      sourceUrl = GameDevicesUdevSourceUrl
      sourceRepository = GameDevicesUdevSourceRepository

  fetch:
    url: GameDevicesUdevSourceUrl
    sha256: GameDevicesUdevSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `meson_version: '>=1.0'`; the build only installs data.
    "meson >=1.0"
    "ninja >=1.10"

  buildDeps:
    discard

  config:
    discard

  files udevRules:
    ## `usr/lib/udev/rules.d/71-*.rules`.
    discard

  build:
    setCurrentOwningPackageOverride("gameDevicesUdevSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[])
      discard pkg.files("udevRules")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
