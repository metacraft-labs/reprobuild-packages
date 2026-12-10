## libglibutil built from its upstream tagged source.
##
## libglibutil is a small set of GLib helpers (logging, idle pools, ring
## buffers, intarrays) maintained alongside libgbinder; libgbinder links it
## and names it in its pkg-config `Requires:`.
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive. Its SHA-256 is the one Debian records for the
## unmodified `libglibutil_1.0.83.orig.tar.gz` in `libglibutil_1.0.83-4.dsc`.
##
## The project ships a plain Makefile and no configure step. Upstream's
## default target builds the debug and release libraries and the `.pc` file;
## `install-dev` installs the release library, headers and `.pc`.
## `KEEP_SYMBOLS=1` leaves stripping to the install mirror instead of calling
## a bare `strip`, as Debian does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibglibutilVersion* = "1.0.83"
  LibglibutilSourceUrl* =
    "https://github.com/sailfishos/libglibutil/archive/refs/tags/" &
      LibglibutilVersion & ".tar.gz"
  LibglibutilSourceHash* =
    "c9f8fda41c7b5eacd30d261b90e2993e4e0179b473444cc647d0730d2d2fa723"
  LibglibutilSourceRepository* = "https://github.com/sailfishos/libglibutil"
  LibglibutilMakeVars* = [
    "LIBDIR=usr/lib",
    "KEEP_SYMBOLS=1",
  ]
  LibglibutilNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "grep",
    "cut",
  ]
  LibglibutilBuildDeps* = [
    "glib2 >=2.32",
  ]

package libglibutilSource:
  versions:
    "1.0.83":
      sourceRevision = LibglibutilVersion
      sourceUrl = LibglibutilSourceUrl
      sourceRepository = LibglibutilSourceRepository

  fetch:
    url: LibglibutilSourceUrl
    sha256: LibglibutilSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile reads its CFLAGS and LIBS for glib-2.0 and gobject-2.0
    ## through pkg-config.
    "pkg-config"
    ## The Makefile reads its version from `gutil_version.h` with grep, cut
    ## and sed, and writes `libglibutil.pc` with sed.
    "sed"
    "grep"
    "cut"

  buildDeps:
    "glib2 >=2.32"

  config:
    discard

  library libGlibutil:
    ## `libglibutil.so.1`, its headers under `include/gutil` and
    ## `libglibutil.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libglibutilSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibglibutilMakeVars,
        skipConfigure = true,
        installTarget = "install-dev")
      discard pkg.library("libGlibutil")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.32"
