## dbus-python, the Python binding for libdbus, from the official PyPI sdist.
##
## dbus-python is built with Meson; it needs libdbus (`dbus-1`) and, for its
## bundled dbus-gmain main-loop integration, GLib. Meson is called directly
## rather than through the meson-python wheel backend, so the extension
## modules `_dbus_bindings` and `_dbus_glib_bindings`, the `dbus` package,
## `dbus-python.h` and `dbus-python.pc` are installed under the prefix
## like any other Meson project. `python=python3` makes Meson build against
## the catalog interpreter on PATH instead of the one Meson itself runs on.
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
  DbusPythonVersion* = "1.5.1"
  DbusPythonSourceUrl* =
    "https://files.pythonhosted.org/packages/f3/cc/23f24bc7cbfec3a0ab508b7e11bc98837d77a91445d5f666a8545353a147/dbus_python-1.5.1.tar.gz"
  DbusPythonSourceHash* =
    "57423cf87d09b7d084f420b55b737fe654c33339b06df77945620d97795c6ac4"
  DbusPythonSourceRepository* = "https://gitlab.freedesktop.org/dbus/dbus-python"
  DbusPythonConfigureOptions* = [
    "python=python3",
    "tests=disabled",
    "doc=disabled",
    "installed_tests=false",
  ]
  DbusPythonBuildEnv* = [
    ("PYTHONNOUSERSITE", "1"),
    ("SOURCE_DATE_EPOCH", "315532800"),
  ]
  DbusPythonNativeBuildDeps* = [
    "meson >=0.60",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "python3 >=3.9",
  ]
  DbusPythonBuildDeps* = [
    "python3 >=3.9",
    "dbus >=1.8",
    "glib2 >=2.40",
  ]

package pythonDbusSource:
  versions:
    "1.5.1":
      sourceRevision = "dbus-python-" & DbusPythonVersion
      sourceUrl = DbusPythonSourceUrl
      sourceRepository = DbusPythonSourceRepository

  fetch:
    url: DbusPythonSourceUrl
    sha256: DbusPythonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.60"
    "ninja >=1.10"
    "gcc >=11"
    ## dbus-1 and glib-2.0 are found through pkg-config.
    "pkg-config"
    ## Meson's python module asks this interpreter for its headers and
    ## install paths; the extensions are built for its ABI.
    "python3 >=3.9"

  buildDeps:
    "python3 >=3.9"
    "dbus >=1.8"
    "glib2 >=2.40"

  config:
    discard

  files dbusPythonModules:
    ## The `dbus` package and its two extension modules under the
    ## interpreter's site-packages, plus `dbus-python.h` and
    ## `dbus-python.pc` for C consumers.
    discard

  build:
    setCurrentOwningPackageOverride("pythonDbusSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @DbusPythonConfigureOptions,
        wrapMode = "nofallback",
        extraEnv = @DbusPythonBuildEnv)
      discard pkg.files("dbusPythonModules")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "python3 >=3.9"
    "dbus >=1.8"
    "glib2 >=2.40"
