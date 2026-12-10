## pycodestyle, the checker behind flake8's `E` and `W` codes, from the
## official PyPI sdist.
##
## pycodestyle is one pure-Python module. The build copies `pycodestyle.py`
## and the `pycodestyle.egg-info` directory setuptools generated into the
## sdist, and publishes the module root through a `python-pycodestyle`
## command, like the catalog's other Python modules. flake8 labels its `E`
## and `W` checkers with `importlib.metadata.distribution("pycodestyle")`,
## so the metadata has to be installed with the module.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/pycodestyle`)
## builds this release and Spack's `py-pycodestyle` (newest 2.14.0) an
## earlier one, both with setuptools and no patches. Spack also declares
## setuptools as a run dependency, which pycodestyle does not import, so
## none is declared here.

import repro_project_dsl

const
  PycodestyleVersion* = "2.15.0"
  PycodestyleSourceUrl* =
    "https://files.pythonhosted.org/packages/86/df/178e41c9ed0ff33c23b3f3757e4e658c889f9abc5ad76ece6cd607b12e9c/pycodestyle-2.15.0.tar.gz"
  PycodestyleSourceHash* =
    "318f5db083869b4c4dad922d0b11124fb27ab181b6730b93371da671e31bd50e"
  PycodestyleSourceRepository* = "https://github.com/PyCQA/pycodestyle"
  PycodestyleModuleRoot* = "share/python-modules"
  PycodestyleInstalledEntries* = ["pycodestyle.py", "pycodestyle.egg-info"]
    ## What the module root holds: the module and its metadata.
  PycodestyleNativeBuildDeps* = ["sh", "rm", "mkdir", "cp", "chmod"]

package pythonPycodestyleSource:
  versions:
    "2.15.0":
      sourceRevision = PycodestyleVersion
      sourceUrl = PycodestyleSourceUrl
      sourceRepository = PycodestyleSourceRepository

  fetch:
    url: PycodestyleSourceUrl
    sha256: PycodestyleSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pycodestyle`:
    build:
      shell "rm -rf $out/" & PycodestyleModuleRoot & " && mkdir -p $out/bin $out/" &
        PycodestyleModuleRoot
      shell "cp -a $extracted/pycodestyle.py $extracted/pycodestyle.egg-info $out/" &
        PycodestyleModuleRoot & "/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pycodestyle"
      shell "chmod +x $out/bin/python-pycodestyle"

  runtimeDeps:
    discard
