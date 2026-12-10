## pyflakes, the checker behind flake8's `F` codes, from the official PyPI sdist.
##
## pyflakes is pure Python. The build copies the `pyflakes` package and the
## `pyflakes.egg-info` directory setuptools generated into the sdist, and
## publishes the module root through a `python-pyflakes` command, like the
## catalog's other Python modules. The metadata is not optional here:
## flake8 labels its `F` checker with `importlib.metadata.distribution("pyflakes")`,
## so a copy without it makes flake8 fail to start.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/pyflakes`) builds
## this release and Spack's `py-pyflakes` (newest 3.4.0) an earlier one,
## both with setuptools and no patches. Spack also declares setuptools as a
## run dependency, which pyflakes 4 does not import, so none is declared
## here.

import repro_project_dsl

const
  PyflakesVersion* = "4.1.0"
  PyflakesSourceUrl* =
    "https://files.pythonhosted.org/packages/9b/43/f4566b992ab97abd18426aeba516a83c7a833230614a2c3f4d3e9d8ff0f0/pyflakes-4.1.0.tar.gz"
  PyflakesSourceHash* =
    "592beb57058eb82eb190fb7514f2081c555c51000b029ff71286a681e6cf2f83"
  PyflakesSourceRepository* = "https://github.com/PyCQA/pyflakes"
  PyflakesModuleRoot* = "share/python-modules"
  PyflakesInstalledEntries* = ["pyflakes", "pyflakes.egg-info"]
    ## What the module root holds: the import package and its metadata.
  PyflakesNativeBuildDeps* = ["sh", "rm", "mkdir", "cp", "chmod"]

package pythonPyflakesSource:
  versions:
    "4.1.0":
      sourceRevision = PyflakesVersion
      sourceUrl = PyflakesSourceUrl
      sourceRepository = PyflakesSourceRepository

  fetch:
    url: PyflakesSourceUrl
    sha256: PyflakesSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pyflakes`:
    build:
      shell "rm -rf $out/" & PyflakesModuleRoot & " && mkdir -p $out/bin $out/" &
        PyflakesModuleRoot
      shell "cp -a $extracted/pyflakes $extracted/pyflakes.egg-info $out/" &
        PyflakesModuleRoot & "/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pyflakes"
      shell "chmod +x $out/bin/python-pyflakes"

  runtimeDeps:
    discard
