## pyfiglet, FIGlet in pure Python, built from its PyPI release.
##
## pyfiglet renders text as ASCII-art banners (`pyfiglet hi`) in any of the
## FIGlet and TOIlet fonts it bundles. It is a library (`import pyfiglet`)
## and a command, both pure Python with nothing outside the standard
## library.
##
## ## What the version pins
##
## 1.0.4 (2025-08-15), the latest release. The fetch is the PyPI sdist; its
## SHA-256 is the digest PyPI publishes for the file, and the bytes
## downloaded on 2026-12-10 match it.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, with `python-setuptools` and `python-packaging` from
## their source recipes (`--tool-provisioning-for <name>=from-source`),
## then `pyfiglet hi`.
##
## ## The build
##
## Upstream's own `setup.py build` runs under the catalog's python3 with the
## catalog's setuptools and packaging module roots on PYTHONPATH. It lays
## out the `pyfiglet` and `pyfiglet.fonts` packages, the fonts as package
## data, under `share/python-modules`. setuptools writes `*.egg-info` and
## `build/` beside `setup.py`, so the step runs on a copy inside `$out` that
## is removed afterwards. Nothing is compiled. Like the catalog's other
## pure-Python modules the tree ships without bytecode, and the launcher
## runs the interpreter with `-B`, so a run never writes bytecode into the
## installed prefix.
##
## `bin/pyfiglet` is a relocatable launcher for upstream's console script
## (`pyfiglet = pyfiglet:main`): it puts the module root first on
## PYTHONPATH and runs `python3 -m pyfiglet`. Library users find the module
## root at `share/python-modules` beside `bin/`. Upstream's man page goes
## to `share/man/man1`.
##
## ## Prior art
##
## Nixpkgs `pkgs/development/python-modules/pyfiglet` builds the same PyPI
## sdist (`fetchPypi`, setuptools format, tests off). Spack `py-pyfiglet` is
## a PythonPackage that needs setuptools to build and run; its newest
## version is 0.8.post1, from before pyfiglet loaded its fonts through
## `importlib.resources` instead of `pkg_resources`, so 1.0.4 needs no
## setuptools at run time. Neither applies a patch or exposes a
## configuration option, so this recipe has none. Nixpkgs installs no man
## page; this recipe installs the one upstream ships.

import repro_project_dsl

const
  PyfigletVersion* = "1.0.4"
  PyfigletSourceUrl* =
    "https://files.pythonhosted.org/packages/c8/e3/0a86276ad2c383ce08d76110a8eec2fe22e7051c4b8ba3fa163a0b08c428/pyfiglet-1.0.4.tar.gz"
  PyfigletSourceHash* =
    "db9c9940ed1bf3048deff534ed52ff2dafbbc2cd7610b17bb5eca1df6d4278ef"
  PyfigletSourceRepository* = "https://github.com/pwaller/pyfiglet"
  PyfigletModuleRoot* = "share/python-modules"
  PyfigletNativeBuildDeps* = [
    "python3 >=3.9",
    "python-setuptools",
    "python-packaging",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  PyfigletRuntimeDeps* = [
    "python3 >=3.9",
  ]

package pyfigletSource:
  versions:
    "1.0.4":
      sourceRevision = PyfigletVersion
      sourceUrl = PyfigletSourceUrl
      sourceRepository = PyfigletSourceRepository

  fetch:
    url: PyfigletSourceUrl
    sha256: PyfigletSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs `setup.py build`; upstream requires Python 3.9 or newer.
    "python3 >=3.9"
    ## `setup.py` imports setuptools, which uses packaging for versions.
    ## Both are pure-Python module roots put on PYTHONPATH for that step.
    "python-setuptools"
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable pyfiglet:
    build:
      shell "rm -rf $out/.pyfiglet-build && mkdir -p $out/.pyfiglet-build $out/bin $out/" &
        PyfigletModuleRoot & " $out/share/man/man1"
      shell "cp -a $extracted/. $out/.pyfiglet-build/src/"
      shell "cd $out/.pyfiglet-build/src && " &
        "PYTHONPATH=\"$(python-setuptools):$(python-packaging)\" " &
        "PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 " &
        "python3 setup.py build " &
        "--build-base $out/.pyfiglet-build/build " &
        "--build-lib $out/" & PyfigletModuleRoot
      shell "rm -rf $out/.pyfiglet-build"
      shell "test -f $out/" & PyfigletModuleRoot & "/pyfiglet/__main__.py && " &
        "test -f $out/" & PyfigletModuleRoot & "/pyfiglet/fonts/standard.flf || " &
        "{ echo 'expected the pyfiglet package and its fonts' >&2; exit 1; }"
      shell "cp $extracted/doc/pyfiglet.1 $out/share/man/man1/pyfiglet.1 && " &
        "chmod 644 $out/share/man/man1/pyfiglet.1"
      # The shell action passes the launcher body as printf's format
      # string, so `%%` writes the `%` of `${0%/*}`.
      shell "printf '#!/bin/sh\\nPYFIGLET_BIN_DIR=${0%%/*}\\n[ \"$PYFIGLET_BIN_DIR\" = \"$0\" ] && PYFIGLET_BIN_DIR=.\\nPYFIGLET_ROOT=$(CDPATH= cd -- \"$PYFIGLET_BIN_DIR/../" &
        PyfigletModuleRoot & "\" && pwd)\\nPYTHONPATH=\"$PYFIGLET_ROOT${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -B -m pyfiglet \"$@\"\\n' > $out/bin/pyfiglet"
      shell "chmod 755 $out/bin/pyfiglet"

  runtimeDeps:
    "python3 >=3.9"
