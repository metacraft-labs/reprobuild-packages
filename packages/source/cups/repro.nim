## CUPS, the OpenPrinting print system, from its GitHub release asset.
##
## CUPS provides the scheduler `cupsd`, the `lp`/`lpr`/`lpstat`/`lpadmin`
## command set, the IPP, socket, LPD and USB backends, `libcups` and its
## headers. Desktop print dialogs and printer panels talk to `cupsd` through
## `libcups` and IPP; the scheduler is socket-activated by systemd.
##
## Digest: computed over the bytes downloaded for this recipe from the
## v2.4.21 release asset; the release publishes no checksum file. The
## asset's detached OpenPGP signature (`.sig`) verifies against the key it
## names, 7082A0A50A2E92640F3880E0E4522DCC9B246FF7, the CUPS release
## manager's; no trusted key certifies that key, so the digest rests on
## the download.
##
## Build status: not built. The recipe is checked by its contract tests with
## a bare `nim` only; the first build runs at landing.
##
## Version: 2.4.21 is the security release of 2026-12-08. Nixpkgs is still
## on 2.4.20.
##
## Service files are installed the way the NetworkManager recipe installs
## them, under the package's own `/usr`: `cups.service`, `cups.socket` and
## `cups.path` in `/usr/lib/systemd/system` and the D-Bus policy
## `cups.conf` in `/usr/share/dbus-1/system.d`. Configuration goes to
## `/etc/cups` and the PAM service file to `/etc/pam.d/cups`.
##
## CUPS's configure reads the build host: its users and groups, whether
## `/usr/lib64`, `/etc/pam.d`, `/etc/xinetd.d` or `/etc/init.d` exist, and
## where `xdg-open` lives. Each of these is fixed here so the build does not
## depend on the machine it runs on: `--libdir=/usr/lib`; `lp` as the CUPS
## user and group and `lpadmin` as the administrators' group (Debian's
## choice); `--with-pam-module=unix` and `PAMDIR=/etc/pam.d` at install;
## no init scripts and no xinetd file; and `xdg-open` by name for the menu
## entry's browser.
##
## Prior art: Nixpkgs `pkgs/by-name/cu/cups/package.nix` (2.4.20) enables
## D-Bus, PAM, libusb, TLS through GnuTLS, raw printing, Avahi, libpaper
## and systemd units; this recipe does the same except:
##
## * DNS-SD (Avahi) is off (`--with-dnssd=no`): the catalog has no Avahi,
##   so CUPS does not discover or share network printers by DNS-SD.
## * libpaper is not enabled: the catalog has no libpaper, so the default
##   paper size comes from the locale.
## * The run directory is `/run/cups`, as Debian and Arch use, rather than
##   `/var/run/cups`.
## * Nixpkgs' install-time path redirections are not needed: `make install`
##   writes under the staging directory.
##
## Like Nixpkgs, `PartOf=cups.service` is removed from `cups.socket`, so
## stopping the service does not stop the socket and later socket
## activation keeps working. The image libraries Nixpkgs still lists
## (libjpeg, libpng, libtiff) are not used by CUPS 2.4's configure.
## Spack's `cups/package.py` builds only `libcups` (`--with-components=core`)
## with GnuTLS; this recipe builds the whole system.
##
## Configurables:
##
## * `libusb` (default `true`) mirrors Nixpkgs' optional `libusb1`: the
##   USB backend talks to printers through libusb. Off, it uses the
##   kernel's `usblp` driver instead.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CupsVersion* = "2.4.21"
  CupsSourceUrl* =
    "https://github.com/OpenPrinting/cups/releases/download/v" & CupsVersion &
      "/cups-" & CupsVersion & "-source.tar.gz"
  CupsSourceHash* =
    "7ec48cf2a818266a31f8c38cb4c986c689f7776605de83b352a55e7281bea70f"
  CupsSourceRepository* = "https://github.com/OpenPrinting/cups"
  CupsLibusbConfigKey* = "package.cupsSource.libusb"
  CupsConfigureOptions* = [
    "--libdir=/usr/lib",
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--with-rundir=/run/cups",
    "--with-tls=gnutls",
    "--enable-dbus",
    "--with-dbusdir=/usr/share/dbus-1",
    "--enable-pam",
    "--with-pam-module=unix",
    "--enable-acl",
    "--enable-raw-printing",
    "--disable-gssapi",
    "--with-dnssd=no",
    "--with-ondemand=systemd",
    "--with-systemd=/usr/lib/systemd/system",
    "--with-rcdir=no",
    "--with-xinetd=no",
    "--with-cups-user=lp",
    "--with-cups-group=lp",
    "--with-system-groups=lpadmin",
    "ac_cv_path_XDGOPEN=xdg-open",
  ]
  CupsInstallMakeVars* = [
    "PAMDIR=/etc/pam.d",
  ]
  CupsSourcePatches* = [
    "sed -i '/PartOf=cups.service/d' src/scheduler/cups.socket.in",
  ]
  CupsNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
    "pkg-config",
    "gzip",
  ]
  CupsBuildDeps* = [
    "gnutls >=3.0",
    "dbus",
    "pam",
    "libusb >=1.0",
    "libacl",
    "zlib",
    "systemd",
  ]

proc cupsConfigureOptions*(libusb: bool): seq[string] =
  ## The configure options for one build; `libusb` selects the USB backend.
  result = @CupsConfigureOptions
  result.add(if libusb: "--enable-libusb" else: "--disable-libusb")

proc cupsLibusbRequested*(): bool =
  ## The `libusb` configurable, `true` unless overridden.
  readConfigurable[bool](CupsLibusbConfigKey)

package cupsSource:
  versions:
    "2.4.21":
      sourceRevision = "v" & CupsVersion
      sourceUrl = CupsSourceUrl
      sourceRepository = CupsSourceRepository

  fetch:
    url: CupsSourceUrl
    sha256: CupsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The release `configure` and `config.status` run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"
    ## GnuTLS, D-Bus, libusb and libsystemd are found through pkg-config.
    "pkg-config"
    ## With zlib present, configure compresses the installed ipptool
    ## examples when it finds gzip; providing it keeps that decision fixed.
    "gzip"

  buildDeps:
    "gnutls >=3.0"
    "dbus"
    "pam"
    "libusb >=1.0"
    ## Access control lists on the scheduler's certificate files.
    "libacl"
    ## Compressed print files and PPDs.
    "zlib"
    ## libsystemd, for socket activation and the journal.
    "systemd"

  config:
    ## Builds the USB backend on libusb (Nixpkgs' `libusb1`); off, the
    ## backend uses the kernel's `usblp` driver.
    libusb: bool = true

  executable cupsd:
    ## `/usr/sbin/cupsd`, the scheduler, started by `cups.socket` or
    ## `cups.service`.
    discard

  executable lpstat:
    ## `/usr/bin/lpstat`, which reports printer and job status.
    discard

  library libCups:
    ## `libcups.so.2`, its headers under `include/cups` and `cups.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("cupsSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = cupsConfigureOptions(cupsLibusbRequested()),
        installMakeVars = @CupsInstallMakeVars,
        srcPatches = @CupsSourcePatches)
      discard pkg.executableAlias("cupsd", sourceName = "cupsd")
      discard pkg.executable("lpstat")
      discard pkg.library("libCups")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "gnutls >=3.0"
    "dbus"
    "pam"
    "libusb >=1.0"
    "libacl"
    "zlib"
    "systemd"
