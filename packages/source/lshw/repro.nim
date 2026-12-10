## lshw built from its upstream release tarball, without its GTK GUI.
##
## lshw lists the machine's hardware as a tree (CPU, memory, buses, disks,
## network and display devices) from `/proc`, `/sys`, DMI and the PCI and
## USB buses, as text, HTML, XML or JSON.
##
## ## Source and digest
##
## Version B.02.20, upstream's latest release, from the ezix.org file area.
## Upstream publishes no checksum or signature for it. The SHA-256 below was
## computed over the tarball downloaded for this recipe (2026-12-10,
## 2,484,139 bytes). The tarball is the `B.02.20` tag's tree plus the
## generated `lshw.spec`, which nixpkgs' fetch of the GitHub tag does not
## carry.
##
## Build status: not built with `repro` (no V2 run). The build commands this
## recipe drives were run by hand with the same variables, against the pinned
## source, on Linux x86_64 (2026-12-10): `lshw -version` printed `B.02.20`,
## and the binary does not link libresolv.
##
## ## Build shape
##
## Upstream's Makefile with no configure step, as nixpkgs and Spack drive
## it, without the `gui` target (that needs GTK 3). The variables:
##
## * `PREFIX=/usr` (nixpkgs passes its store path) and the program in
##   `usr/bin` (`SBINDIR`), as this catalog's other system tools install it.
##   The ID tables go to `usr/share/lshw`, which the program searches,
##   followed by `/usr/share/hwdata`.
## * `VERSION=B.02.20`, as nixpkgs passes it: the Makefile otherwise asks
##   `git describe`, which has no repository to read in a tarball build.
## * `NO_VERSION_CHECK=1`. Without it, lshw links libresolv and looks up
##   upstream's newest version in DNS every time it reports its own version;
##   a package should not reach the network to print `-version`. nixpkgs
##   keeps upstream's default here.
## * `STRIP=true` leaves stripping to the install mirror.
## * `SQLITE=0 ZLIB=0`, upstream's defaults, spelt out: the program needs
##   neither library.
##
## `make install` compiles the message catalogs with `msgfmt` (gettext), and
## the Makefile runs `make` by name for its subdirectories.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LshwVersion* = "B.02.20"
  LshwSourceUrl* =
    "https://ezix.org/software/files/lshw-" & LshwVersion & ".tar.gz"
  LshwSourceHash* =
    "06d9cf122422220e5dc94e8ea5b01816a69bb6b59368f63d7f21fff31fc6922a"
  LshwSourceRepository* = "https://github.com/lyonel/lshw"
  LshwMakeVars* = [
    "PREFIX=/usr",
    "SBINDIR=/usr/bin",
    "VERSION=" & LshwVersion,
    "NO_VERSION_CHECK=1",
    "STRIP=true",
    "SQLITE=0",
    "ZLIB=0",
  ]
  LshwNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "gettext",
  ]

package lshwSource:
  versions:
    "B.02.20":
      sourceRevision = LshwVersion
      sourceUrl = LshwSourceUrl
      sourceRepository = LshwSourceRepository

  fetch:
    url: LshwSourceUrl
    sha256: LshwSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## C++ (`c++`).
    "gcc >=11"
    ## `msgfmt` compiles the message catalogs that `make install` installs.
    "gettext"

  config:
    discard

  executable lshw:
    ## `usr/bin/lshw`, its man page, the ID tables under `usr/share/lshw`
    ## and the message catalogs.
    discard

  build:
    setCurrentOwningPackageOverride("lshwSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LshwMakeVars,
        skipConfigure = true)
      discard pkg.executable("lshw")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
