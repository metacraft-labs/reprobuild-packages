## UPower, the power-device enumeration daemon, from its GitLab tag archive.
##
## `upowerd` owns `org.freedesktop.UPower` on the system bus and reports
## batteries, AC adapters, UPS units and peripheral batteries to desktop
## shells, power panels and `power-profiles-daemon`. The package also
## installs the `upower` client, `libupower-glib` with its GObject
## introspection data, its udev rules and hwdb entries, and the polkit
## policy.
##
## Digest: computed over the bytes downloaded for this recipe from the
## v1.91.5 tag archive; the release publishes no tarball or checksum. As a
## cross-check, the unpacked tree has the same NAR hash as Nixpkgs'
## `fetchFromGitLab` pin of the same tag
## (`sha256-1ccMs+iA3H0xt9pYKsXV/0zBYjWsvmfqMoJ+/ZJvwDI=`). GitLab
## generates the archive on request, so if its bytes ever change the
## digest has to be taken again.
##
## Build status: not built. The recipe is checked by its contract tests with
## a bare `nim` only; the first build runs at landing.
##
## Service files are installed the way the NetworkManager recipe installs
## them, under the package's own `/usr`: `upower.service` in
## `/usr/lib/systemd/system`, the D-Bus policy in
## `/usr/share/dbus-1/system.d` and the bus activation file in
## `/usr/share/dbus-1/system-services`. The udev rules and hwdb entries go
## to `/usr/lib/udev`, and `UPower.conf` to `/etc/UPower`. The polkit rule
## `/usr/share/polkit-1/rules.d/org.freedesktop.upower.rules` is installed
## too; it allows only `root` the login1 `*-ignore-inhibit` actions, so it
## grants no other user anything.
##
## Prior art: Nixpkgs `pkgs/by-name/up/upower/package.nix` builds the same
## release with the same backend and directories. Differences:
##
## * Manual pages and gtk-doc are off: they need xsltproc, the DocBook
##   stylesheets and gtk-doc, which the catalog does not have.
## * libimobiledevice support is off (`idevice=disabled`; Nixpkgs'
##   `useIMobileDevice` defaults on): the catalog has no libimobiledevice,
##   so iPhone and iPad batteries are not reported.
## * The installed tests are not built; Nixpkgs installs them into a
##   separate output.
## * Nixpkgs still lists libusb, which UPower 1.91 no longer uses.
##
## libudev comes from eudev, as for the catalog's libgudev. polkit's own
## gettext ITS rules translate the policy file (`GETTEXTDATADIRS`), as the
## accountsservice recipe does. Spack has no UPower package.
##
## Configurables:
##
## * `introspection` (default `true`) mirrors Nixpkgs' `withIntrospection`:
##   it builds `UPowerGlib-1.0.gir` and its typelib, which GNOME Shell and
##   other GObject-introspection consumers load.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  UpowerVersion* = "1.91.5"
  UpowerSourceUrl* =
    "https://gitlab.freedesktop.org/upower/upower/-/archive/v" &
      UpowerVersion & "/upower-v" & UpowerVersion & ".tar.gz"
  UpowerSourceHash* =
    "d900f175e39fbc0dfd8632f7c70606e10f79903ee4171d199aa777dfa3a396e2"
  UpowerSourceRepository* = "https://gitlab.freedesktop.org/upower/upower"
  UpowerIntrospectionConfigKey* = "package.upowerSource.introspection"
  UpowerConfigureOptions* = [
    "os_backend=linux",
    "sysconfdir=/etc",
    "localstatedir=/var",
    "systemdsystemunitdir=/usr/lib/systemd/system",
    "udevrulesdir=/usr/lib/udev/rules.d",
    "udevhwdbdir=/usr/lib/udev/hwdb.d",
    "polkit=enabled",
    "idevice=disabled",
    "man=false",
    "gtk-doc=false",
    "installed_tests=false",
  ]
  UpowerNativeBuildDeps* = [
    "meson >=0.60",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "glib2 >=2.76",
    "python3",
    "gettext",
    "gobject-introspection",
    "ldd >=2.42",
  ]
  UpowerBuildDeps* = [
    "glib2 >=2.76",
    "gobject-introspection",
    "glib2-introspection",
    "libgudev >=238",
    "eudev >=3.2",
    "polkit >=0.103",
  ]
  UpowerRuntimeDeps* = [
    "glib2 >=2.76",
    "libgudev >=238",
    "eudev >=3.2",
    "polkit >=0.103",
  ]

proc upowerConfigureOptions*(introspection: bool): seq[string] =
  ## The Meson options for one build; `introspection` builds the GIR and
  ## typelib for `libupower-glib`.
  result = @UpowerConfigureOptions
  result.add(if introspection: "introspection=enabled"
             else: "introspection=disabled")

proc upowerIntrospectionRequested*(): bool =
  ## The `introspection` configurable, `true` unless overridden.
  readConfigurable[bool](UpowerIntrospectionConfigKey)

proc upowerBuildEnv*(): seq[(string, string)] =
  ## Points g-ir-scanner at GLib's GIR files and msgfmt at polkit's ITS
  ## rules.
  let glib2Introspection = sourcePackageInstallRoot("glib2-introspection")
  let polkit = sourcePackageInstallRoot("polkit")
  @[
    ("GI_GIR_PATH", glib2Introspection & "/usr/share/gir-1.0"),
    ("XDG_DATA_DIRS", glib2Introspection & "/usr/share"),
    ("GETTEXTDATADIRS", polkit & "/usr/share/gettext"),
  ]

package upowerSource:
  versions:
    "1.91.5":
      sourceRevision = "v" & UpowerVersion
      sourceUrl = UpowerSourceUrl
      sourceRepository = UpowerSourceRepository

  fetch:
    url: UpowerSourceUrl
    sha256: UpowerSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.60"
    "ninja >=1.10"
    "gcc >=11"
    "pkg-config"
    ## Meson's gnome module runs gdbus-codegen and glib-mkenums.
    "glib2 >=2.76"
    ## gdbus-codegen and g-ir-scanner are Python programs.
    "python3"
    ## msgfmt, for the translations and the polkit policy.
    "gettext"
    ## g-ir-scanner and g-ir-compiler.
    "gobject-introspection"
    ## g-ir-scanner runs ldd on its temporary introspection binary; the
    ## catalog's relocatable ldd works where glibc's `/lib` loader paths do
    ## not, as for pango and gtk4.
    "ldd >=2.42"

  buildDeps:
    "glib2 >=2.76"
    ## `gobject-introspection-1.0.pc`, which the introspection feature
    ## looks up.
    "gobject-introspection"
    ## GLib's GIR files, which UPowerGlib-1.0.gir includes.
    "glib2-introspection"
    "libgudev >=238"
    ## libudev, which gudev-1.0 requires.
    "eudev >=3.2"
    "polkit >=0.103"

  config:
    ## Builds `UPowerGlib-1.0` introspection data (Nixpkgs'
    ## `withIntrospection`).
    introspection: bool = true

  executable upowerd:
    ## `/usr/libexec/upowerd`, started by `upower.service` or by D-Bus
    ## activation of `org.freedesktop.UPower`.
    discard

  executable upower:
    ## `/usr/bin/upower`, which lists devices and follows their changes.
    discard

  library libUpowerGlib:
    ## `libupower-glib.so.3`, its headers and `upower-glib.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("upowerSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions =
          upowerConfigureOptions(upowerIntrospectionRequested()),
        wrapMode = "nofallback",
        extraEnv = upowerBuildEnv())
      discard pkg.executableAlias("upowerd", sourceName = "upowerd")
      discard pkg.executable("upower")
      discard pkg.library("libUpowerGlib")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The libraries `upowerd` and `libupower-glib` link.
    "glib2 >=2.76"
    "libgudev >=238"
    "eudev >=3.2"
    "polkit >=0.103"
