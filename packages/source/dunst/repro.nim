## dunst, the lightweight notification daemon, from its upstream tag
## archive, built for Wayland.
##
## dunst implements the freedesktop.org notification D-Bus interface and
## draws notifications on the `wlr-layer-shell` overlay; many Sway and i3
## configurations start it instead of mako. `dunstctl` controls a running
## daemon.
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive of `v1.13.2`. Its SHA-256 was computed over bytes
## downloaded from Fedora's source mirror, whose recorded SHA-512 they
## match; Arch records the same SHA-256 for this URL, and Debian's
## `dunst_1.13.2.orig.tar.gz` is the same file.
##
## Build status: not built.
##
## Upstream's own Makefile, driven without a configure step as nixpkgs
## (pkgs/by-name/du/dunst) and Fedora do, with `VERSION` passed explicitly
## so the version is not read from an enclosing git checkout. nixpkgs
## exposes `withX11` and `withWayland`, both on; this recipe builds the
## Wayland backend only (`X11=0`), because the X11 backend needs libXinerama
## and libXScrnSaver, which the catalog does not have yet. `DUNSTIFY=0`
## leaves out the `dunstify` client, which links libnotify; the daemon and
## `dunstctl` are built. `SYSTEMD=1` installs the systemd user unit, as
## Fedora does, instead of probing for systemd's pkg-config file. The man
## pages are generated with pod2man (Perl). The Wayland protocol headers
## ship pre-generated in the archive, so wayland-scanner is not needed.
##
## `SYSCONF_FORCE_NEW=1` always installs the default `dunstrc`: left to the
## Makefile's probe, an existing file in the install tree leaves the
## `install-dunstrc` rule undefined and `make install` fails. Upstream's
## `install-dunst` also installs `dunstify.1` whether or not dunstify is
## built; the recipe deletes that page after the install.
##
## `dunstctl` is a shell script: it calls `dbus-send` and `busctl`, and
## `dunstctl rules` needs `jq`. nixpkgs wraps it with coreutils and dbus on
## PATH; here those tools come from the host. nixpkgs also links librsvg so
## that gdk-pixbuf can load SVG icons; the catalog has no librsvg recipe
## yet, so SVG icons do not load.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DunstVersion* = "1.13.2"
  DunstSourceUrl* =
    "https://github.com/dunst-project/dunst/archive/refs/tags/v" &
      DunstVersion & ".tar.gz"
  DunstSourceHash* =
    "c68645cecef4a45840cd67c19a18a3a21ecae6b331e9864c2b745c31aee5fc85"
  DunstSourceRepository* = "https://github.com/dunst-project/dunst"
  DunstMakeVars* = [
    "PREFIX=/usr",
    "SYSCONFDIR=/etc/xdg",
    "VERSION=" & DunstVersion,
    "WAYLAND=1",
    "X11=0",
    "DUNSTIFY=0",
    "SYSTEMD=1",
    "SYSCONF_FORCE_NEW=1",
  ]
  DunstRemoveDunstifyManPage* =
    "rm -f \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/man/man1/dunstify.1\""
    ## Upstream installs this page with the daemon's even when `DUNSTIFY=0`.
  DunstNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "perl",
    "sed",
    "find",
  ]
  DunstBuildDeps* = [
    "glib2 >=2.44",
    "gdk-pixbuf",
    "cairo",
    "pango",
    "wayland",
    "wayland-protocols",
  ]
  DunstRuntimeDeps* = [
    "glib2 >=2.44",
    "gdk-pixbuf",
    "cairo",
    "pango",
    "wayland",
    "dbus",
  ]

package dunstSource:
  versions:
    "1.13.2":
      sourceRevision = "v" & DunstVersion
      sourceUrl = DunstSourceUrl
      sourceRepository = DunstSourceRepository

  fetch:
    url: DunstSourceUrl
    sha256: DunstSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile reads every library's flags through pkg-config.
    "pkg-config"
    ## `pod2man` writes the man pages.
    "perl"
    ## The Makefile lists sources with find and fills in the D-Bus and
    ## systemd service files and the man page sources with sed.
    "sed"
    "find"

  buildDeps:
    ## glib-2.0 and gio-2.0.
    "glib2 >=2.44"
    "gdk-pixbuf"
    "cairo"
    ## pangocairo.
    "pango"
    ## wayland-client and wayland-cursor.
    "wayland"
    ## The Makefile asks pkg-config for its data directory.
    "wayland-protocols"

  config:
    discard

  executable dunst:
    ## `bin/dunst` and `bin/dunstctl`, the default `dunstrc` under
    ## `etc/xdg/dunst`, the D-Bus activation file, the systemd user unit,
    ## the man pages and the shell completions.
    discard

  build:
    setCurrentOwningPackageOverride("dunstSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DunstMakeVars,
        skipConfigure = true,
        postInstallCommands = @[DunstRemoveDunstifyManPage])
      discard pkg.executable("dunst")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.44"
    "gdk-pixbuf"
    "cairo"
    "pango"
    "wayland"
    ## `dunstctl` talks to the daemon with dbus-send, and the daemon is
    ## activated through the session bus.
    "dbus"
