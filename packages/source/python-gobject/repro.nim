## PyGObject, the GObject-introspection binding for Python, from the
## official PyPI sdist.
##
## PyGObject 3.50 is the last series that loads typelibs through
## gobject-introspection's `libgirepository-1.0`; 3.52 and later need
## GLib's `girepository-2.0`, which the catalog's GLib recipes do not
## publish. This recipe therefore builds 3.50.2 against the catalog's
## gobject-introspection package.
##
## Meson is called directly rather than through the meson-python wheel
## backend. pycairo integration and the upstream test suite are disabled,
## so neither cairo nor pycairo nor g-ir-scanner is needed. At run time
## `gi` loads typelibs: those of GLib, GObject and Gio come from
## glib2-introspection.
##
## `meson install` byte-compiles the installed Python sources, as Nixpkgs
## and Spack leave it doing: a read-only store cannot get `.pyc` files
## written at run time. `SOURCE_DATE_EPOCH` makes Python write hash-based
## `.pyc` files instead of ones keyed by the source file's mtime, so the
## bytecode is reproducible. The value is the one the engine's Python
## convention and Nixpkgs use.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PygobjectVersion* = "3.50.2"
  PygobjectSourceUrl* =
    "https://files.pythonhosted.org/packages/a7/5d/f2946cc6c1baf56dee6e942af8cfa16472538a8ad9d780d9f484e7554288/pygobject-3.50.2.tar.gz"
  PygobjectSourceHash* =
    "ece6b860aab77cb649fdfc6e88d8a83765e7a62f7ffd39a628d6e2a0d397a7ff"
  PygobjectSourceRepository* = "https://gitlab.gnome.org/GNOME/pygobject"
  PygobjectConfigureOptions* = [
    "python=python3",
    "pycairo=disabled",
    "tests=false",
  ]
  PygobjectBuildEnv* = [
    ("PYTHONNOUSERSITE", "1"),
    ("SOURCE_DATE_EPOCH", "315532800"),
  ]
  PygobjectNativeBuildDeps* = [
    "meson >=0.64",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "python3 >=3.9",
  ]
  PygobjectBuildDeps* = [
    "python3 >=3.9",
    "glib2 >=2.64",
    "gobject-introspection >=1.64",
    "libffi >=3.0",
  ]
  PygobjectRuntimeDeps* = [
    "python3 >=3.9",
    "glib2 >=2.64",
    "gobject-introspection >=1.64",
    "libffi >=3.0",
    "glib2-introspection",
  ]

package pythonGobjectSource:
  versions:
    "3.50.2":
      sourceRevision = PygobjectVersion
      sourceUrl = PygobjectSourceUrl
      sourceRepository = PygobjectSourceRepository

  fetch:
    url: PygobjectSourceUrl
    sha256: PygobjectSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.64"
    "ninja >=1.10"
    "gcc >=11"
    ## glib-2.0, gobject-2.0, gio-2.0, gmodule-2.0, libffi and
    ## gobject-introspection-1.0 are found through pkg-config.
    "pkg-config"
    ## Meson's python module asks this interpreter for its headers and
    ## install paths; `_gi` is built for its ABI.
    "python3 >=3.9"

  buildDeps:
    "python3 >=3.9"
    "glib2 >=2.64"
    ## `libgirepository-1.0` and its headers.
    "gobject-introspection >=1.64"
    "libffi >=3.0"

  config:
    discard

  files pygobjectModules:
    ## The `gi` package with its `_gi` extension module under the
    ## interpreter's site-packages, plus `pygobject.h` and
    ## `pygobject-3.0.pc` for C consumers.
    discard

  build:
    setCurrentOwningPackageOverride("pythonGobjectSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @PygobjectConfigureOptions,
        wrapMode = "nofallback",
        extraEnv = @PygobjectBuildEnv)
      discard pkg.files("pygobjectModules")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "python3 >=3.9"
    "glib2 >=2.64"
    "gobject-introspection >=1.64"
    "libffi >=3.0"
    ## GLib-2.0, GObject-2.0 and Gio-2.0 typelibs, which `gi.repository`
    ## loads at import time.
    "glib2-introspection"
