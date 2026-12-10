## The libxml2 Python binding (`import libxml2`), built from libxml2 2.13.5.
##
## libxml2's Python module lives in its own source tree and is built by
## its own autotools build with `--with-python`: `libxml2mod.so` (the C
## extension, linked against the libxml2 built beside it), `libxml2.py`
## and `drv_libxml2.py`, installed under
## `lib/python3.X/site-packages`. itstool needs it, which is why it is
## its own package: the catalog's `libxml2` recipe builds the C library
## only (`--without-python`), and turning the binding on there would put
## Python into the build of every libxml2 consumer. nixpkgs makes the
## same split (`python3.pkgs.libxml2` is libxml2 with
## `pythonSupport = true`, its `py` output), and Spack offers it as
## libxml2's `+python` variant, off by default.
##
## Source: the same release tarball, digest and configure flags as the
## catalog's `libxml2` recipe (2.13.5 from download.gnome.org, SHA-256
## computed over the downloaded bytes), with `--with-python` in place of
## `--without-python`. Keep the two recipes on the same release: the
## module checks the library version it was built with.
##
## `make install` byte-compiles `drv_libxml2.py` and `libxml2.py`
## (automake's `python_PYTHON`), as the Meson-built bindings in this
## catalog do: a read-only store cannot get `.pyc` files written at run
## time. `SOURCE_DATE_EPOCH` makes Python write hash-based `.pyc` files
## rather than ones keyed by the source mtime, so the bytecode is
## reproducible.
##
## Status: not built.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  PythonLibxml2Version* = "2.13.5"
  PythonLibxml2SourceUrl* =
    "https://download.gnome.org/sources/libxml2/2.13/libxml2-" &
      PythonLibxml2Version & ".tar.xz"
  PythonLibxml2SourceHash* =
    "74fc163217a3964257d3be39af943e08861263c4231f9ef5b496b6f6d4c7b2b6"
  PythonLibxml2SourceRepository* = "https://gitlab.gnome.org/GNOME/libxml2"
  PythonLibxml2ConfigureOptions* = [
    "--disable-static",
    "--with-python",
    "--without-history",
    "--without-html",
    "--without-debug",
  ]
  PythonLibxml2BuildEnv* = [
    ("PYTHONNOUSERSITE", "1"),
    ("SOURCE_DATE_EPOCH", "315532800"),
  ]
  PythonLibxml2NativeBuildDeps* = [
    "autoconf",
    "automake",
    "libtool",
    "make",
    "gcc >=11",
    "pkg-config",
    "cmp",
    "diff",
    "awk",
    "python3 >=3.9",
  ]
  PythonLibxml2BuildDeps* = [
    "zlib >=1.2.11",
    "python3 >=3.9",
  ]
  PythonLibxml2RuntimeDeps* = [
    "zlib >=1.2.11",
    "python3 >=3.9",
  ]

package pythonLibxml2Source:
  versions:
    "2.13.5":
      sourceRevision = "v" & PythonLibxml2Version
      sourceUrl = PythonLibxml2SourceUrl
      sourceRepository = PythonLibxml2SourceRepository

  fetch:
    url: PythonLibxml2SourceUrl
    sha256: PythonLibxml2SourceHash
    extractStrip: 1

  nativeBuildDeps:
    "autoconf"
    "automake"
    "libtool"
    "make"
    "gcc >=11"
    ## configure finds the interpreter's headers through its
    ## `python-3.X.pc`.
    "pkg-config"
    "cmp"
    "diff"
    "awk"
    ## configure's `AM_PATH_PYTHON` picks the interpreter whose ABI and
    ## site-packages directory the module is built for.
    "python3 >=3.9"

  buildDeps:
    "zlib >=1.2.11"
    "python3 >=3.9"

  config:
    discard

  files pythonLibxml2Modules:
    ## `libxml2mod.so`, `libxml2.py` and `drv_libxml2.py` under
    ## `lib/python3.X/site-packages`, beside the libxml2 they link.
    discard

  build:
    setCurrentOwningPackageOverride("pythonLibxml2Source")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @PythonLibxml2ConfigureOptions,
        extraEnv = @PythonLibxml2BuildEnv)
      discard pkg.files("pythonLibxml2Modules")
      ## `files` registers the collection only; the mirror under
      ## `.repro/output/install` is where itstool's build and wrapper
      ## find the module.
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib >=1.2.11"
    "python3 >=3.9"
