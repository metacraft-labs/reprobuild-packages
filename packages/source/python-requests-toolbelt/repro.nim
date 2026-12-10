## requests-toolbelt from the official PyPI sdist: its pure-Python packages,
## built by upstream's `setup.py` with the catalog's setuptools, without pip.
##
## Source: the PyPI sdist of requests-toolbelt 1.0.0, the newest release. Its
## SHA-256 is the digest PyPI publishes for the file, and it matches the bytes
## downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 139 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports `requests_toolbelt.multipart.encoder` from the module root
## `python-requests-toolbelt` prints, with the catalog's `python-requests` and
## what it imports beside it.
##
## The package imports `requests` (`>=2.0.1,<3`). Like the catalog's other
## Python modules, the module root holds this project only; the consumer puts
## requests beside it (HTTPie copies the catalog's `python-requests` into its
## own prefix). Building does not import requests.
##
## The build copies the sdist into a scratch directory inside `$out` and runs
## upstream's `setup.py build_py` there under the build host's `python3`,
## with the catalog's `python-packaging` and `python-setuptools` module roots
## first on `PYTHONPATH`. `build_py` copies the packages `setup.py` declares
## into `share/python-modules`, the module root `python-requests-toolbelt`
## prints, and the build writes no bytecode.
##
## No wheel is built. The catalog's `python-setuptools` installs setuptools
## without its `setuptools.egg-info`, whose entry points register setuptools'
## commands, so `egg_info`, and with it `bdist_wheel` and the PEP 517
## `build_wheel` hook, stop with `invalid command 'egg_info'`. `build_py` is a
## `distutils` command and needs none of them. Like the catalog's other
## Python modules, the module root has no `.dist-info`.
##
## Prior art: Nixpkgs `python3Packages.requests-toolbelt` (the same PyPI
## sdist, setuptools, `dependencies = [ requests ]`) and Spack
## `py-requests-toolbelt` (setuptools, run dependency `py-requests@2.0.1:2`).
## Neither offers options.

import repro_project_dsl

const
  RequestsToolbeltVersion* = "1.0.0"
  RequestsToolbeltSourceUrl* =
    "https://files.pythonhosted.org/packages/f3/61/d7545dafb7ac2230c70d38d31cbfe4cc64f7144dc41f6e4e4b78ecd9f5bb/requests-toolbelt-1.0.0.tar.gz"
  RequestsToolbeltSourceSha256* =
    "7681a0a3d047012b5bdc0ee37d7f8f07ebe76ab08caeccfc3921ce23c88d5bc6"
  ## `setup.py` runs without writing bytecode, beside the copied sources or
  ## into the module root, and without user site-packages.
  RequestsToolbeltBuildEnv* = "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"

package pythonRequestsToolbeltSource:
  versions:
    "1.0.0":
      sourceRevision = RequestsToolbeltVersion
      sourceUrl = RequestsToolbeltSourceUrl
      sourceRepository = "https://github.com/requests/toolbelt"

  fetch:
    url: RequestsToolbeltSourceUrl
    sha256: RequestsToolbeltSourceSha256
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

  executable `python-requests-toolbelt`:
    build:
      shell "rm -rf $out/.requests-toolbelt-build $out/share/python-modules && " &
        "mkdir -p $out/.requests-toolbelt-build $out/bin $out/share/python-modules"
      shell "cp -a $extracted/. $out/.requests-toolbelt-build/src/ && chmod -R u+w $out/.requests-toolbelt-build"
      shell "cd $out/.requests-toolbelt-build/src && " & RequestsToolbeltBuildEnv & " " &
        "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\" " &
        "python3 -c 'import runpy, sys, setuptools; sys.argv[0] = \"setup.py\"; " &
        "runpy.run_path(\"setup.py\", run_name=\"__main__\")' " &
        "build_py --build-lib $out/share/python-modules"
      shell "rm -rf $out/.requests-toolbelt-build"
      shell "test -f $out/share/python-modules/requests_toolbelt/__init__.py && " &
        "test -f $out/share/python-modules/requests_toolbelt/multipart/encoder.py"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-requests-toolbelt"
      shell "chmod +x $out/bin/python-requests-toolbelt"

  runtimeDeps:
    ## Imports `requests`; the catalog realizes it as `python-requests`.
    "python-requests"
