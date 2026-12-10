## `ii` from source: suckless's FIFO-based IRC client, built with
## upstream's own Makefile.
##
## ## What the version pins
##
## ii 2.0, upstream's newest release (2022-10-04), from
## `https://dl.suckless.org/tools/`. The SHA-256 is the one upstream
## publishes for it in `https://dl.suckless.org/tools/sha256sums.txt`; the
## tarball downloaded from there hashes to it, and nixpkgs pins the same
## digest. Built in the cloud sandbox (V2).
##
## ## How it builds
##
## The tarball ships no configure script and no `config.mk`: its settings
## (`PREFIX`, `MANPREFIX`, `DOCPREFIX`) sit at the top of the Makefile. So
## this is the plain-make shape, `autotools_package`
## with `skipConfigure`, which hands `PREFIX=/usr` to both make steps the way
## nixpkgs hands over its `PREFIX=$(out)`. `make install` writes
## `usr/bin/ii`, the manual page with the release substituted for its
## `VERSION` placeholder (`usr/share/man/man1/ii.1`), and README, FAQ and
## LICENSE under `usr/share/doc/ii`.
##
## The Makefile takes the compiler from `CC` and the flags from `CFLAGS`,
## `CPPFLAGS` and `LDFLAGS` as the build environment sets them, so nothing
## is forced on the make command line beyond the prefix; nixpkgs likewise
## only forwards its `CC`. ii links nothing but the C library: it compiles
## its own `strlcpy.c` rather than probing for one.
##
## ## Options
##
## Neither nixpkgs nor Spack (which has no ii package) exposes an option for
## it, and upstream has no build-time features, so the recipe has none.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  IiVersion* = "2.0"
  IiSourceUrl* = "https://dl.suckless.org/tools/ii-" & IiVersion & ".tar.gz"
  IiSourceSha256* =
    "4f67afcd208c07939b88aadbf21497a702ad0a07f9b5a6ce861f9f39ffe5425b"
  IiMakeVars* = ["PREFIX=/usr"]

package iiSource:
  versions:
    "2.0":
      sourceRevision = "2.0"
      sourceUrl = IiSourceUrl
      sourceRepository = "https://git.suckless.org/ii"

  fetch:
    url: "https://dl.suckless.org/tools/ii-2.0.tar.gz"
    sha256: "4f67afcd208c07939b88aadbf21497a702ad0a07f9b5a6ce861f9f39ffe5425b"
    # The release tarball wraps its files in one `ii-2.0/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # `make install` substitutes the release into the manual page with sed.
    "sed"

  config:
    discard

  executable ii:
    discard

  build:
    setCurrentOwningPackageOverride("iiSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = @IiMakeVars, skipConfigure = true)
      discard pkg.executable("ii")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
