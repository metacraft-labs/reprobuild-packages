## linuxconsoletools built from its upstream release tarball.
##
## The Linux console project's input tools: `jstest` and `jscal` to test and
## calibrate joysticks on the legacy `/dev/input/js*` interface,
## `jscal-store` and `jscal-restore` to keep a calibration across replugs,
## `evdev-joystick` to set evdev axis dead zones, the force-feedback testers
## `fftest`, `ffset` and `ffcfstress`, and `inputattach`, which attaches
## serial input devices to the kernel's input layer.
##
## Source: the SourceForge release `linuxconsoletools-1.8.1.tar.bz2`
## (2022-05-21; there is no later release). Its SHA-256 is the one
## SourceForge publishes for the file, and the bytes downloaded for this
## recipe hash to the same value. Status: built from this recipe.
##
## The project ships plain Makefiles and no configure step. The same make
## variables go to the build and the install, because `jscal-store` and
## `jscal-restore` embed `PREFIX` when they are generated at build time and
## the udev rules embed it at install time.
##
## Differences from nixpkgs' `linuxConsoleTools` (which builds every tool
## against SDL2):
##
## * `ffmvforce`, the one tool that needs SDL2, is left out by naming the
##   other tools in `PROGRAMS` and their man pages in `MANPAGES`, so the
##   package needs no SDL and no pkg-config. The other three force-feedback
##   tools are kept, which upstream's `DISABLE_FORCEFEEDBACK` would drop.
## * `PREFIX=/usr` for both steps. nixpkgs passes its prefix to the install
##   step only, so its generated scripts name `/usr/local`.
## * Upstream installs its udev helper and the Stelladaptor rules under
##   `$(DESTDIR)/lib/udev`, outside the prefix; they are moved under
##   `$(PREFIX)/lib/udev`, the merged-/usr location, as Debian moves them
##   to udev's own directory. The Stelladaptor rules run
##   `/usr/bin/evdev-joystick` by that absolute path, and `jscal-store`
##   (`/bin/sh`) and `jscal-restore` (`/bin/bash`) call `udevadm` and keep
##   calibrations in `/var/lib/joystick`, so they work on an image that
##   installs the package at `/usr` with those host tools present.
##
## `SYSTEMD_SUPPORT` stays off, as in nixpkgs: it only adds an
## `sd_notify` call to `inputattach`, and upstream ships no unit file.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LinuxconsoletoolsVersion* = "1.8.1"
  LinuxconsoletoolsSourceUrl* =
    "https://downloads.sourceforge.net/project/linuxconsole/" &
      "linuxconsoletools-" & LinuxconsoletoolsVersion & ".tar.bz2"
  LinuxconsoletoolsSourceHash* =
    "4da29745c782b7db18f5f37c49e77bf163121dd3761e2fc7636fa0cbf35c2456"
  LinuxconsoletoolsSourceRepository* =
    "https://sourceforge.net/p/linuxconsole/code"
  ## Every upstream program except `ffmvforce`, in upstream's order.
  LinuxconsoletoolsPrograms* = [
    "inputattach",
    "jstest", "jscal", "jscal-restore", "jscal-store", "evdev-joystick",
    "fftest", "ffset", "ffcfstress",
  ]
  ## The man pages of exactly those programs.
  LinuxconsoletoolsManPages* = [
    "inputattach.1",
    "jstest.1", "jscal.1", "jscal-restore.1", "jscal-store.1",
    "evdev-joystick.1",
    "fftest.1", "ffset.1", "ffcfstress.1",
  ]
  LinuxconsoletoolsMakeVars* = [
    "PREFIX=/usr",
    "CC=gcc",
    "PROGRAMS=inputattach jstest jscal jscal-restore jscal-store " &
      "evdev-joystick fftest ffset ffcfstress",
    "MANPAGES=inputattach.1 jstest.1 jscal.1 jscal-restore.1 " &
      "jscal-store.1 evdev-joystick.1 fftest.1 ffset.1 ffcfstress.1",
  ]
  ## Install the udev helper and rules under the prefix, not under `/lib`.
  LinuxconsoletoolsUdevDirPatch* =
    "sed -i 's|\\$(DESTDIR)/lib/udev|$(DESTDIR)$(PREFIX)/lib/udev|g' " &
      "./src/utils/Makefile"
  LinuxconsoletoolsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
  ]

package linuxconsoletoolsSource:
  versions:
    "1.8.1":
      sourceRevision = "release-" & LinuxconsoletoolsVersion
      sourceUrl = LinuxconsoletoolsSourceUrl
      sourceRepository = LinuxconsoletoolsSourceRepository

  fetch:
    url: LinuxconsoletoolsSourceUrl
    sha256: LinuxconsoletoolsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## GNU make: the Makefiles use `ifndef`, `override` and target-specific
    ## variables.
    "make"
    "gcc >=11"
    ## Generates `jscal-store`, `jscal-restore` and the udev rules from
    ## their `.in` templates, and applies the udev directory patch.
    "sed"

  buildDeps:
    discard

  config:
    discard

  executable inputattach:
    ## Attaches a serial input device (touchscreen, joystick, keyboard) to
    ## the kernel input layer; `inputattach --help` lists the modes.
    discard

  executable jstest:
    ## Shows the axes and buttons of a `/dev/input/js*` joystick.
    discard

  executable jscal:
    ## Calibrates a joystick and remaps its axes and buttons.
    discard

  executable `evdev-joystick`:
    ## Shows and sets the dead zone and fuzz of an evdev joystick.
    discard

  executable fftest:
    ## Plays each force-feedback effect type on an evdev device.
    discard

  executable ffset:
    ## Sets a force-feedback device's gain and autocenter.
    discard

  executable ffcfstress:
    ## Stress-tests a device's constant-force effect.
    discard

  build:
    setCurrentOwningPackageOverride("linuxconsoletoolsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LinuxconsoletoolsMakeVars,
        skipConfigure = true,
        srcPatches = @[LinuxconsoletoolsUdevDirPatch])
      discard pkg.executable("inputattach")
      discard pkg.executable("jstest")
      discard pkg.executable("jscal")
      discard pkg.executable("evdev-joystick")
      discard pkg.executable("fftest")
      discard pkg.executable("ffset")
      discard pkg.executable("ffcfstress")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
