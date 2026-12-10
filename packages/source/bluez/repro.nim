## BlueZ, the Linux Bluetooth stack, from its kernel.org release tarball.
##
## BlueZ provides `bluetoothd` (the daemon that owns `org.bluez` on the
## system bus), the OBEX daemon `obexd`, the mesh daemon
## `bluetooth-meshd`, `bluetoothctl`, `btmon`, the deprecated
## `hciconfig`/`hcitool`/`rfcomm`/`sdptool` tools, `libbluetooth` and its
## headers, the HID2HCI udev helper, the MIDI, NFC and Sixaxis plugins and
## the CUPS `bluetooth` backend. Desktop Bluetooth panels and PipeWire's
## Bluetooth audio talk to `bluetoothd` over D-Bus.
##
## Digest: the SHA-256 is the one in kernel.org's signed `sha256sums.asc` for
## `pub/linux/bluetooth/` (the signature checks against the kernel.org
## checksum autosigner key). The bytes downloaded for this recipe match it.
##
## Build status: not built. The recipe is checked by its contract tests with
## a bare `nim` only; the first build runs at landing.
##
## Service files are installed the way the NetworkManager recipe installs
## them, under the package's own `/usr`: system and user units in
## `/usr/lib/systemd/{system,user}`, the D-Bus policy in
## `/usr/share/dbus-1/system.d`, bus activation files in
## `/usr/share/dbus-1/{system-services,services}`, udev rules and `hid2hci`
## in `/usr/lib/udev`. `--sysconfdir=/etc` makes the daemons read
## `/etc/bluetooth/*.conf`, and `make install` puts the default
## `main.conf`, `input.conf` and `network.conf` there.
##
## Prior art: Nixpkgs `pkgs/by-name/bl/bluez/package.nix` (5.87) and this
## recipe enable the same features (library, deprecated tools, mesh, MIDI,
## NFC, Sixaxis, HID2HCI, logger, PIE, CUPS backend, external ell, systemd)
## and pass the same service directories. Differences:
##
## * Manual pages are off (`--disable-manpages`): 5.88 needs rst2man for
##   them and the catalog has no docutils.
## * `--enable-btpclient` and `--enable-health` are not passed: btpclient
##   is never installed, and 5.88 has no health profile option.
## * Nixpkgs' `lreadline.patch` is not applied. It links the readline
##   clients through `READLINE_LIBS` from pkg-config, for a readline that
##   does not record its terminfo library; the catalog's `libreadline.so`
##   records `libtinfow` as a needed library, so `-lreadline` links. The
##   patch would also need autoreconf. Its other patch, the UUID discovery
##   crash fix 82af2bea, is part of 5.88.
## * libudev comes from eudev, as for the catalog's libgudev.
## * The Python test scripts (Nixpkgs `installTests`) are not installed.
## * Like Nixpkgs, the diagnostic programs BlueZ builds but does not
##   install (`btmgmt`, `obexctl`, `avinfo`, `btinfo`, ...) are copied from
##   `tools/` into `/usr/bin` after `make install`. `gatttool`, which
##   Nixpkgs also copies, no longer exists in 5.88. The step fails when
##   `build/tools/btmgmt` is missing, so a moved build directory cannot
##   make it copy nothing and still succeed.
## * The zsh completion for `bluetoothctl` (`_bluetoothctl`) is installed,
##   as upstream does by default.
##
## The CUPS backend directory: `--enable-cups` makes configure ask
## `pkg-config cups --variable=cups_serverbin` where to install the
## `bluetooth` backend, and fall back to `$(libdir)/cups/backend`. `cups` is
## a build dependency so that the answer comes from the catalog's CUPS
## (`/usr/lib/cups`, the same as the fallback) and never from a `cups.pc`
## that happens to be on the build host. It is not a runtime dependency:
## the backend is run by `cupsd`, and BlueZ needs nothing from CUPS.
##
## Spack has no BlueZ package.
##
## Configurables:
##
## * `experimental` (default `false`) mirrors Nixpkgs' `enableExperimental`
##   and passes `--enable-experimental`, which builds the experimental
##   plugins and interfaces.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  BluezVersion* = "5.88"
  BluezSourceUrl* =
    "https://www.kernel.org/pub/linux/bluetooth/bluez-" & BluezVersion &
      ".tar.xz"
  BluezSourceHash* =
    "6952c39eb5f8b0ee712cc50ab3bcff03be17c410dd97ca640f4849d9a1653ba3"
  BluezSourceRepository* = "https://git.kernel.org/pub/scm/bluetooth/bluez.git"
  BluezExperimentalConfigKey* = "package.bluezSource.experimental"
  BluezConfigureOptions* = [
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--disable-manpages",
    "--enable-library",
    "--enable-deprecated",
    "--enable-mesh",
    "--enable-midi",
    "--enable-nfc",
    "--enable-sixaxis",
    "--enable-hid2hci",
    "--enable-logger",
    "--enable-pie",
    "--enable-cups",
    "--enable-external-ell",
    "--enable-systemd",
    "--with-dbusconfdir=/usr/share",
    "--with-dbussystembusdir=/usr/share/dbus-1/system-services",
    "--with-dbussessionbusdir=/usr/share/dbus-1/services",
    "--with-systemdsystemunitdir=/usr/lib/systemd/system",
    "--with-systemduserunitdir=/usr/lib/systemd/user",
    "--with-udevdir=/usr/lib/udev",
  ]
  BluezExtraToolsCommand* =
    "if [ ! -x build/tools/btmgmt ]; then " &
      "echo 'bluez: build/tools/btmgmt not found' >&2; exit 1; fi; " &
      "for f in build/tools/*; do " &
      "if [ -f \"$f\" ] && [ -x \"$f\" ]; then " &
      "install -Dm755 \"$f\" " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/${f##*/}\"; fi; done"
  BluezNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  BluezRuntimeDeps* = [
    "glib2 >=2.36",
    "dbus >=1.10",
    "eudev >=3.2",
    "ell >=0.39",
    "json-c >=0.13",
    "alsa-lib",
    "libical",
    "readline >=6.0",
  ]
  BluezBuildDeps* = @BluezRuntimeDeps & @["cups"]

proc bluezConfigureOptions*(experimental: bool): seq[string] =
  ## The configure options for one build; `experimental` adds
  ## `--enable-experimental`.
  result = @BluezConfigureOptions
  if experimental:
    result.add("--enable-experimental")

proc bluezExperimentalRequested*(): bool =
  ## The `experimental` configurable, `false` unless overridden.
  readConfigurable[bool](BluezExperimentalConfigKey)

package bluezSource:
  versions:
    "5.88":
      sourceRevision = BluezVersion
      sourceUrl = BluezSourceUrl
      sourceRepository = BluezSourceRepository

  fetch:
    url: BluezSourceUrl
    sha256: BluezSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The release `configure` and `config.status` run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## Every library below is found through pkg-config.
    "pkg-config"

  buildDeps:
    "glib2 >=2.36"
    "dbus >=1.10"
    ## libudev >= 196, for the HID2HCI helper, the Sixaxis plugin and
    ## device discovery.
    "eudev >=3.2"
    ## The external ell, for the mesh daemon and the ell-based tools.
    "ell >=0.39"
    ## The mesh daemon's configuration store.
    "json-c >=0.13"
    ## The BLE-MIDI plugin.
    "alsa-lib"
    ## obexd's vCard and vCalendar support.
    "libical"
    ## `bluetoothctl` and the other interactive clients.
    "readline >=6.0"
    ## Only for `cups.pc`'s `cups_serverbin`, the CUPS backend directory.
    "cups"

  config:
    ## Passes `--enable-experimental` (Nixpkgs' `enableExperimental`).
    experimental: bool = false

  executable bluetoothctl:
    ## `/usr/bin/bluetoothctl`, the interactive client for `bluetoothd`.
    ## The daemons themselves live in `/usr/libexec/bluetooth` and are
    ## started by their units; they reach consumers through the install
    ## tree.
    discard

  library libBluetooth:
    ## `libbluetooth.so.3`, its headers under `include/bluetooth` and
    ## `bluez.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("bluezSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = bluezConfigureOptions(bluezExperimentalRequested()),
        postInstallCommands = @[BluezExtraToolsCommand])
      discard pkg.executable("bluetoothctl")
      discard pkg.library("libBluetooth")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.36"
    "dbus >=1.10"
    "eudev >=3.2"
    "ell >=0.39"
    "json-c >=0.13"
    "alsa-lib"
    "libical"
    "readline >=6.0"
