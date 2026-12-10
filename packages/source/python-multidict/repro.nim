## multidict from the official PyPI sdist: its pure-Python build
## (`MULTIDICT_NO_EXTENSIONS=1`), made by upstream's `setup.py` with the
## catalog's setuptools, without pip.
##
## Source: the PyPI sdist of multidict 7.2.1, the newest release. Its SHA-256
## is the digest PyPI publishes for the file, and it matches the bytes
## downloaded from it. 7.x requires Python 3.11 or newer.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 130 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports multidict 7.2.1 from the module root `python-multidict` prints, and
## its `MultiDict` is the pure-Python class of `multidict._multidict_py`.
##
## multidict ships a C accelerator (`multidict._multidict`) and a complete
## pure-Python implementation (`multidict._multidict_py`). With
## `MULTIDICT_NO_EXTENSIONS` set, upstream's `setup.py` declares no extension
## module, and at import time the package falls back to the Python classes
## when `_multidict` is absent. This recipe builds that pure-Python package,
## so it needs no C compiler and no Python headers, and the module root is
## the same on every interpreter and architecture.
##
## The build copies the sdist into a scratch directory inside `$out` and runs
## upstream's `setup.py build_py` there under the build host's `python3`,
## with the catalog's `python-packaging` and `python-setuptools` module roots
## first on `PYTHONPATH`. setuptools reads the project's metadata from
## `pyproject.toml` (its PEP 639 license fields need setuptools 77 or newer;
## the catalog's is 80.9.0). `build_py` copies the `multidict` package and
## the package data `pyproject.toml` lists (the C API headers and
## `__init__.pxd`, as in upstream's wheels) into `share/python-modules`, the
## module root `python-multidict` prints, and the build writes no bytecode.
##
## No wheel is built. The catalog's `python-setuptools` installs setuptools
## without its `setuptools.egg-info`, whose entry points register setuptools'
## commands, so `egg_info`, and with it `bdist_wheel` and the PEP 517
## `build_wheel` hook, stop with `invalid command 'egg_info'`. `build_py` is a
## `distutils` command and needs none of them. Like the catalog's other
## Python modules, the module root has no `.dist-info`.
##
## Prior art: Nixpkgs `python3Packages.multidict` (6.7.1 from GitHub) and
## Spack `py-multidict` (newest 7.1.0) both compile the C extension with
## setuptools and offer no switch for a pure-Python build; neither has other
## options. This recipe deviates on purpose: the pure-Python build keeps the
## catalog's Python modules free of a C toolchain and of a per-interpreter
## ABI. Upstream's other build knobs (`MULTIDICT_DEBUG_BUILD`, the sanitizer
## builds) only affect the extension and do not apply.

import repro_project_dsl

const
  MultidictVersion* = "7.2.1"
  MultidictSourceUrl* =
    "https://files.pythonhosted.org/packages/7b/6b/29ef8e752f5854dcc267ded0652c475bec99b86f255957a0d4fcad657b18/multidict-7.2.1.tar.gz"
  MultidictSourceSha256* =
    "e8af3e6f1bdbc31fd762b094133b478b89988eaebc63cbe82b1d9e3bbd15cede"
  ## `setup.py` runs without writing bytecode, beside the copied sources or
  ## into the module root, and without user site-packages. The build adds
  ## MULTIDICT_NO_EXTENSIONS=1, upstream's switch for the pure-Python build.
  MultidictBuildEnv* = "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"

package pythonMultidictSource:
  versions:
    "7.2.1":
      sourceRevision = MultidictVersion
      sourceUrl = MultidictSourceUrl
      sourceRepository = "https://github.com/aio-libs/multidict"

  fetch:
    url: MultidictSourceUrl
    sha256: MultidictSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## Upstream's `setup.py` runs under the build host's interpreter;
    ## multidict 7.x declares `requires-python >= 3.11`.
    "python3 >=3.11"
    "python-setuptools"
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-multidict`:
    build:
      shell "rm -rf $out/.multidict-build $out/share/python-modules && " &
        "mkdir -p $out/.multidict-build $out/bin $out/share/python-modules"
      shell "cp -a $extracted/. $out/.multidict-build/src/ && chmod -R u+w $out/.multidict-build"
      shell "cd $out/.multidict-build/src && " & MultidictBuildEnv & " " &
        "MULTIDICT_NO_EXTENSIONS=1 " &
        "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\" " &
        "python3 -c 'import runpy, sys, setuptools; sys.argv[0] = \"setup.py\"; " &
        "runpy.run_path(\"setup.py\", run_name=\"__main__\")' " &
        "build_py --build-lib $out/share/python-modules"
      shell "rm -rf $out/.multidict-build"
      # The pure-Python implementation is there and no extension module is.
      shell "test -f $out/share/python-modules/multidict/__init__.py && " &
        "test -f $out/share/python-modules/multidict/_multidict_py.py && " &
        "set -- $out/share/python-modules/multidict/*.so && test ! -e \"$1\""
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-multidict"
      shell "chmod +x $out/bin/python-multidict"

  runtimeDeps:
    ## Pure Python with no imports outside the standard library on 3.11 and
    ## newer (`typing-extensions` was needed only before 3.11); the consumer
    ## supplies the interpreter.
    discard
