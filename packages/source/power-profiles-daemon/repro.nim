## power-profiles-daemon, from its GitLab tag archive.
##
## power-profiles-daemon owns `org.freedesktop.UPower.PowerProfiles` (and
## the older `net.hadess.PowerProfiles`) on the system bus and switches the
## machine between the power-saver, balanced and performance profiles
## through `platform_profile`, the Intel and AMD P-state drivers and the
## AMD GPU controls. Desktop power menus and `powerprofilesctl` drive it.
## It watches batteries through UPower.
##
## Digest: computed over the bytes downloaded for this recipe from the 0.30
## tag archive; the release publishes no tarball or checksum. As a
## cross-check, the unpacked tree has the same NAR hash as Nixpkgs'
## `fetchFromGitLab` pin of the same tag
## (`sha256-iQUhA46BEln8pyIBxM/MY7An8BzfiFjxZdR/tUIj4S4=`). GitLab
## generates the archive on request, so if its bytes ever change the
## digest has to be taken again.
##
## Build status: not built. The recipe is checked by its contract tests with
## a bare `nim` only; the first build runs at landing.
##
## Version: 0.30 (2025-02-18) is the newest release.
##
## Service files are installed the way the NetworkManager recipe installs
## them, under the package's own `/usr`: `power-profiles-daemon.service` in
## `/usr/lib/systemd/system`, and for each of its two bus names the D-Bus
## policy in `/usr/share/dbus-1/system.d` and the activation file in
## `/usr/share/dbus-1/system-services`. The polkit policy goes to
## `/usr/share/polkit-1/actions`: like Nixpkgs, the recipe sets polkit's
## `policydir` through `PKG_CONFIG_POLKIT_GOBJECT_1_POLICYDIR` rather than
## take whatever path polkit's pkg-config file holds.
##
## Prior art: Nixpkgs `pkgs/by-name/po/power-profiles-daemon/package.nix`
## builds the same release. Differences:
##
## * gtk-doc, the `powerprofilesctl` manual page and the bash and zsh
##   completions are off: they need gtk-doc, argparse-manpage, shtab and
##   bash-completion, which the catalog does not have.
## * The tests are off: they need python-dbusmock and umockdev.
## * `powerprofilesctl` is installed as upstream ships it, a Python script
##   run through `/usr/bin/env python3`; it needs python-gobject and GLib's
##   typelibs at run time, which `runtimeDeps` lists. Nixpkgs wraps it
##   instead.
##
## Like gtk4 and mutter, the recipe takes `xmllint` from libxml2 for the
## GResource step, which strips blanks from the embedded D-Bus interface
## XML. libudev comes from eudev, as for the catalog's libgudev. Spack has
## no power-profiles-daemon package.
##
## Configurables: none. Nixpkgs exposes no override arguments for it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PowerProfilesDaemonVersion* = "0.30"
  PowerProfilesDaemonSourceUrl* =
    "https://gitlab.freedesktop.org/upower/power-profiles-daemon/-/archive/" &
      PowerProfilesDaemonVersion & "/power-profiles-daemon-" &
      PowerProfilesDaemonVersion & ".tar.gz"
  PowerProfilesDaemonSourceHash* =
    "90f2c95024861d9f4062abedd514084939224e7a49edd468f001af7260ec8e6c"
  PowerProfilesDaemonSourceRepository* =
    "https://gitlab.freedesktop.org/upower/power-profiles-daemon"
  PowerProfilesDaemonConfigureOptions* = [
    "systemdsystemunitdir=/usr/lib/systemd/system",
    "gtk_doc=false",
    "pylint=disabled",
    "tests=false",
    "manpage=disabled",
    "bashcomp=disabled",
  ]
  PowerProfilesDaemonBuildEnv* = [
    ("PKG_CONFIG_POLKIT_GOBJECT_1_POLICYDIR", "/usr/share/polkit-1/actions"),
  ]
  PowerProfilesDaemonNativeBuildDeps* = [
    "meson >=0.59",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "glib2",
    "python3",
    "libxml2",
  ]
  PowerProfilesDaemonBuildDeps* = [
    "glib2",
    "libgudev >=234",
    "eudev >=3.2",
    "upower",
    "polkit >=0.99",
  ]
  PowerProfilesDaemonRuntimeDeps* = [
    "glib2",
    "libgudev >=234",
    "eudev >=3.2",
    "upower",
    "polkit >=0.99",
    "python3",
    "python-gobject",
    "glib2-introspection",
  ]

package powerProfilesDaemonSource:
  versions:
    "0.30":
      sourceRevision = PowerProfilesDaemonVersion
      sourceUrl = PowerProfilesDaemonSourceUrl
      sourceRepository = PowerProfilesDaemonSourceRepository

  fetch:
    url: PowerProfilesDaemonSourceUrl
    sha256: PowerProfilesDaemonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.59"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    ## Meson's gnome module runs glib-compile-resources and glib-mkenums.
    "glib2"
    ## Meson's python module looks the interpreter up; glib-mkenums runs
    ## on it.
    "python3"
    ## xmllint, for the GResource step's `xml-stripblanks`.
    "libxml2"

  buildDeps:
    "glib2"
    "libgudev >=234"
    ## libudev, which gudev-1.0 requires.
    "eudev >=3.2"
    ## upower-glib, for the battery level that drives the power-saver
    ## action.
    "upower"
    "polkit >=0.99"

  config:
    discard

  executable powerProfilesDaemon:
    ## `/usr/libexec/power-profiles-daemon`, started by its unit or by
    ## D-Bus activation.
    discard

  executable powerprofilesctl:
    ## `/usr/bin/powerprofilesctl`, the command-line client.
    discard

  build:
    setCurrentOwningPackageOverride("powerProfilesDaemonSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @PowerProfilesDaemonConfigureOptions,
        wrapMode = "nofallback",
        extraEnv = @PowerProfilesDaemonBuildEnv)
      discard pkg.executableAlias("powerProfilesDaemon",
        sourceName = "power-profiles-daemon")
      discard pkg.executable("powerprofilesctl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2"
    "libgudev >=234"
    "eudev >=3.2"
    "upower"
    "polkit >=0.99"
    ## `powerprofilesctl` imports `gi` and loads GLib's and Gio's typelibs.
    "python3"
    "python-gobject"
    "glib2-introspection"
