## defusedxml from the official PyPI sdist: its pure-Python package, built by
## upstream's `setup.py` with the catalog's setuptools, without pip.
##
## Source: the PyPI sdist of defusedxml 0.7.1, the newest stable release
## (0.8.0rc2 is a pre-release). Its SHA-256 is the digest PyPI publishes for
## the file, and it matches the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 152 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports `defusedxml.ElementTree` from the module root `python-defusedxml`
## prints and parses XML with it.
##
## The build copies the sdist into a scratch directory inside `$out` and runs
## upstream's `setup.py build_py` there under the build host's `python3`, with
## the catalog's `python-packaging` and `python-setuptools` module roots first
## on `PYTHONPATH`. `build_py` copies the package `setup.py` declares into
## `share/python-modules`, the module root `python-defusedxml` prints, and the
## build writes no bytecode. setuptools is imported before `setup.py` runs,
## so the `distutils` that `setup.py` imports first is setuptools' own
## (Python 3.12 removed the standard library's).
##
## No wheel is built. The catalog's `python-setuptools` installs setuptools
## without its `setuptools.egg-info`, whose entry points register setuptools'
## commands, so `egg_info`, and with it `bdist_wheel` and the PEP 517
## `build_wheel` hook, stop with `invalid command 'egg_info'`. `build_py` is a
## `distutils` command and needs none of them. Like the catalog's other
## Python modules, the module root has no `.dist-info`.
##
## Prior art: Nixpkgs `python3Packages.defusedxml` and Spack `py-defusedxml`
## both build it with setuptools and give it no dependencies and no options.
## Nixpkgs packages the 0.8.0rc2 pre-release from GitHub; Spack's newest
## version is this sdist, with the same digest.

import repro_project_dsl

const
  DefusedxmlVersion* = "0.7.1"
  DefusedxmlSourceUrl* =
    "https://files.pythonhosted.org/packages/0f/d5/c66da9b79e5bdb124974bfe172b4daf3c984ebd9c2a06e2b8a4dc7331c72/defusedxml-0.7.1.tar.gz"
  DefusedxmlSourceSha256* =
    "1bb3032db185915b62d7c6209c5a8792be6a32ab2fedacc84e01b52c51aa3e69"
  ## `setup.py` runs without writing bytecode, beside the copied sources or
  ## into the module root, and without user site-packages.
  DefusedxmlBuildEnv* = "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"

package pythonDefusedxmlSource:
  versions:
    "0.7.1":
      sourceRevision = DefusedxmlVersion
      sourceUrl = DefusedxmlSourceUrl
      sourceRepository = "https://github.com/tiran/defusedxml"

  fetch:
    url: DefusedxmlSourceUrl
    sha256: DefusedxmlSourceSha256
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

  executable `python-defusedxml`:
    build:
      shell "rm -rf $out/.defusedxml-build $out/share/python-modules && " &
        "mkdir -p $out/.defusedxml-build $out/bin $out/share/python-modules"
      shell "cp -a $extracted/. $out/.defusedxml-build/src/ && chmod -R u+w $out/.defusedxml-build"
      shell "cd $out/.defusedxml-build/src && " & DefusedxmlBuildEnv & " " &
        "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\" " &
        "python3 -c 'import runpy, sys, setuptools; sys.argv[0] = \"setup.py\"; " &
        "runpy.run_path(\"setup.py\", run_name=\"__main__\")' " &
        "build_py --build-lib $out/share/python-modules"
      shell "rm -rf $out/.defusedxml-build"
      shell "test -f $out/share/python-modules/defusedxml/__init__.py && " &
        "test -f $out/share/python-modules/defusedxml/minidom.py"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-defusedxml"
      shell "chmod +x $out/bin/python-defusedxml"

  runtimeDeps:
    ## Pure Python with no imports outside the standard library; the
    ## consumer supplies the interpreter.
    discard
