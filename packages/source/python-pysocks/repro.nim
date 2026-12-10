## PySocks from the official PyPI sdist: its two pure-Python modules, built by
## upstream's `setup.py` with the catalog's setuptools, without pip.
##
## Source: the PyPI sdist of PySocks 1.7.1, the newest release. Its SHA-256
## is the digest PyPI publishes for the file, and it matches the bytes
## downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 132 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports `socks` 1.7.1 and `sockshandler` from the module root
## `python-pysocks` prints.
##
## PySocks is two top-level modules, `socks` and `sockshandler`. The build
## copies the sdist into a scratch directory inside `$out` and runs
## upstream's `setup.py build_py` there under the build host's `python3`,
## with the catalog's `python-packaging` and `python-setuptools` module roots
## first on `PYTHONPATH`. `build_py` copies the modules `setup.py` declares
## directly into `share/python-modules`, the module root `python-pysocks`
## prints, and the build writes no bytecode.
##
## No wheel is built. The catalog's `python-setuptools` installs setuptools
## without its `setuptools.egg-info`, whose entry points register setuptools'
## commands, so `egg_info`, and with it `bdist_wheel` and the PEP 517
## `build_wheel` hook, stop with `invalid command 'egg_info'`. `build_py` is a
## `distutils` command and needs none of them. Like the catalog's other
## Python modules, the module root has no `.dist-info`.
##
## Prior art: Nixpkgs `python3Packages.pysocks` (`format = "setuptools"`,
## the same sdist, no dependencies, tests off) and Spack `py-pysocks`
## (setuptools, no variants). Neither offers options.

import repro_project_dsl

const
  PysocksVersion* = "1.7.1"
  PysocksSourceUrl* =
    "https://files.pythonhosted.org/packages/bd/11/293dd436aea955d45fc4e8a35b6ae7270f5b8e00b53cf6c024c83b657a11/PySocks-1.7.1.tar.gz"
  PysocksSourceSha256* =
    "3f8804571ebe159c380ac6de37643bb4685970655d3bba243530d6558b799aa0"
  ## `setup.py` runs without writing bytecode, beside the copied sources or
  ## into the module root, and without user site-packages.
  PysocksBuildEnv* = "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"

package pythonPysocksSource:
  versions:
    "1.7.1":
      sourceRevision = PysocksVersion
      sourceUrl = PysocksSourceUrl
      sourceRepository = "https://github.com/Anorov/PySocks"

  fetch:
    url: PysocksSourceUrl
    sha256: PysocksSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Upstream's `setup.py` runs under the build host's interpreter.
    "python3 >=3.9"
    "python-setuptools"
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-pysocks`:
    build:
      shell "rm -rf $out/.pysocks-build $out/share/python-modules && " &
        "mkdir -p $out/.pysocks-build $out/bin $out/share/python-modules"
      shell "cp -a $extracted/. $out/.pysocks-build/src/ && chmod -R u+w $out/.pysocks-build"
      shell "cd $out/.pysocks-build/src && " & PysocksBuildEnv & " " &
        "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\" " &
        "python3 -c 'import runpy, sys, setuptools; sys.argv[0] = \"setup.py\"; " &
        "runpy.run_path(\"setup.py\", run_name=\"__main__\")' " &
        "build_py --build-lib $out/share/python-modules"
      shell "rm -rf $out/.pysocks-build"
      shell "test -f $out/share/python-modules/socks.py && " &
        "test -f $out/share/python-modules/sockshandler.py"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pysocks"
      shell "chmod +x $out/bin/python-pysocks"

  runtimeDeps:
    ## Pure Python with no imports outside the standard library; the
    ## consumer supplies the interpreter.
    discard
