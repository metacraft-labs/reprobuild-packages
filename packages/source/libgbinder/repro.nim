## libgbinder built from its upstream tagged source.
##
## libgbinder is a GLib-style client and server library for the Linux binder
## IPC: it opens `/dev/binder`-class devices (or binderfs nodes), speaks the
## AIDL and HIDL wire formats and lets userspace outside Android register and
## call binder services. The Python binding `python-gbinder` is built on it.
##
## Upstream publishes no release assets, only tags, so the fetch pins the
## GitHub tag archive. Its SHA-256 is the one Debian records for the
## unmodified `libgbinder_1.1.56.orig.tar.gz` in `libgbinder_1.1.56-1.dsc`.
##
## Like libglibutil it is a plain Makefile with no configure step. It finds
## libglibutil through pkg-config, and 1.1.56 requires libglibutil 1.0.83 or
## later (its RPM spec's `libglibutil_version`).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LibgbinderVersion* = "1.1.56"
  LibgbinderSourceUrl* =
    "https://github.com/mer-hybris/libgbinder/archive/refs/tags/" &
      LibgbinderVersion & ".tar.gz"
  LibgbinderSourceHash* =
    "2e6f95954cd507c9308ad607c41f7321098a58607700e505a7ac076a1658bcba"
  LibgbinderSourceRepository* = "https://github.com/mer-hybris/libgbinder"
  LibgbinderMakeVars* = [
    "LIBDIR=usr/lib",
    "KEEP_SYMBOLS=1",
  ]
  LibgbinderNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
  ]
  LibgbinderBuildDeps* = [
    "glib2 >=2.32",
    "libglibutil >=1.0.83",
  ]

package libgbinderSource:
  versions:
    "1.1.56":
      sourceRevision = LibgbinderVersion
      sourceUrl = LibgbinderSourceUrl
      sourceRepository = LibgbinderSourceRepository

  fetch:
    url: LibgbinderSourceUrl
    sha256: LibgbinderSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## glib-2.0, gobject-2.0 and libglibutil are found through pkg-config.
    "pkg-config"
    ## The Makefile writes `libgbinder.pc` with sed.
    "sed"

  buildDeps:
    "glib2 >=2.32"
    "libglibutil >=1.0.83"

  config:
    discard

  library libGbinder:
    ## `libgbinder.so.1`, its headers under `include/gbinder` and
    ## `libgbinder.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("libgbinderSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @LibgbinderMakeVars,
        skipConfigure = true,
        installTarget = "install-dev")
      discard pkg.library("libGbinder")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "glib2 >=2.32"
    "libglibutil >=1.0.83"
