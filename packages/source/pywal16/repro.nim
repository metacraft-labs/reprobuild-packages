## pywal16, the 16-colour fork of pywal, built from its PyPI release.
##
## `wal -i <image>` generates a colour scheme from a wallpaper, applies it
## to the running terminals and writes it out in many formats (shell,
## JSON, Xresources, CSS, ...) under `~/.cache/wal`. The package is pure
## Python with nothing outside the standard library.
##
## ## What the version pins
##
## 3.8.15 (2026-04-11), the latest release. The fetch is the PyPI sdist; its
## SHA-256 is the digest PyPI publishes for the file, and the bytes
## downloaded on 2026-12-10 match it.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, then `wal` on a generated PNG with the `wal` backend and
## ImageMagick on PATH.
##
## ## The build
##
## The sdist's `pywal` directory is copied to `share/python-modules` as it
## is, the way the catalog's pure-Python module recipes install theirs. It
## is byte-identical to the `pywal` tree of upstream's published wheel
## (`pywal16-3.8.15-py3-none-any.whl`, 347 files), colour schemes,
## templates and backends included. Upstream's `setup.py` names only the
## `pywal` package and brings in `backends/`, `colorschemes/` and
## `templates/` through `include_package_data`; under the catalog's
## setuptools module root, which carries no entry-point metadata, it falls
## back to distutils' `build_py`, which ignores that option and drops all
## three. Nothing is compiled, and the launcher runs the interpreter with
## `-B`, so a run never writes bytecode into the installed prefix.
##
## `bin/wal` is a relocatable launcher for upstream's console script
## (`wal = pywal.__main__:main`): it puts the module root first on
## PYTHONPATH and runs `python3 -m pywal`. Upstream's man page `wal.1` goes
## to `share/man/man1`, where Nixpkgs installs it too.
##
## ## Backends and what they need at run time
##
## The default backend, `wal`, runs ImageMagick (`magick`, or `convert`
## from ImageMagick 6) from PATH; Nixpkgs puts ImageMagick on its wrapper's
## PATH. The catalog has no ImageMagick identity yet, so this recipe cannot
## name it: install ImageMagick on the host, or pick another backend with
## `wal --backend`. ImageMagick is a run-time need only; the build does not
## use it.
##
## Nixpkgs' `withColorthief`, `withColorz`, `withFastColorthief`,
## `withHaishoku` and `withModernColorthief` switches add the optional
## Python backends. All five default to off there, which is what this
## recipe builds. It offers no switch for them, because their modules
## (colorthief, colorz, fast-colorthief, haishoku, modern_colorthief, and
## Pillow or SciPy beneath them) are not in the catalog.
##
## ## Prior art
##
## Nixpkgs `pkgs/by-name/py/pywal16` builds the GitHub tag of the same
## version with setuptools as the build system, wraps `wal` with
## ImageMagick on PATH and installs `wal.1`. This recipe installs the same
## package tree without running setuptools, for the reason above, and does
## not wrap ImageMagick in, which the catalog cannot name yet. Spack has no
## pywal package. This recipe applies no patch.

import repro_project_dsl

const
  Pywal16Version* = "3.8.15"
  Pywal16SourceUrl* =
    "https://files.pythonhosted.org/packages/5c/20/051723abec22086f7d808064a148568880878f251a6edeff0e46dfe785c7/pywal16-3.8.15.tar.gz"
  Pywal16SourceHash* =
    "aa01949f21e9a2a3d72305f19c5e366df81da9806ad3321da294d68b48d6ddd0"
  Pywal16SourceRepository* = "https://github.com/eylles/pywal16"
  Pywal16ModuleRoot* = "share/python-modules"
  Pywal16NativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]
  Pywal16RuntimeDeps* = [
    "python3 >=3.11",
  ]

package pywal16Source:
  versions:
    "3.8.15":
      sourceRevision = Pywal16Version
      sourceUrl = Pywal16SourceUrl
      sourceRepository = Pywal16SourceRepository

  fetch:
    url: Pywal16SourceUrl
    sha256: Pywal16SourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The build only copies files; Python is a run-time need.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable wal:
    build:
      shell "mkdir -p $out/bin $out/" & Pywal16ModuleRoot &
        " $out/share/man/man1"
      shell "cp -a $extracted/pywal $out/" & Pywal16ModuleRoot & "/"
      shell "test -f $out/" & Pywal16ModuleRoot & "/pywal/__main__.py && " &
        "test -f $out/" & Pywal16ModuleRoot & "/pywal/backends/wal.py && " &
        "test -d $out/" & Pywal16ModuleRoot & "/pywal/colorschemes/dark && " &
        "test -d $out/" & Pywal16ModuleRoot & "/pywal/templates || " &
        "{ echo 'expected the pywal package with its schemes and templates' >&2; exit 1; }"
      shell "cp $extracted/data/man/man1/wal.1 $out/share/man/man1/wal.1 && " &
        "chmod 644 $out/share/man/man1/wal.1"
      # The shell action passes the launcher body as printf's format
      # string, so `%%` writes the `%` of `${0%/*}`.
      shell "printf '#!/bin/sh\\nWAL_BIN_DIR=${0%%/*}\\n[ \"$WAL_BIN_DIR\" = \"$0\" ] && WAL_BIN_DIR=.\\nWAL_ROOT=$(CDPATH= cd -- \"$WAL_BIN_DIR/../" &
        Pywal16ModuleRoot & "\" && pwd)\\nPYTHONPATH=\"$WAL_ROOT${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -B -m pywal \"$@\"\\n' > $out/bin/wal"
      shell "chmod 755 $out/bin/wal"

  runtimeDeps:
    "python3 >=3.11"
