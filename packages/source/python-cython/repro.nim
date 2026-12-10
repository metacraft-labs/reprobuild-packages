## Cython sourced from the official PyPI release.
##
## Cython translates `.pyx` modules to C. The catalog uses it at build time
## only: `python-gbinder` generates its extension module from `gbinder.pyx`.
## Cython runs as plain Python when its optional compiled accelerators are
## absent, so this realization copies the source packages and compiles
## nothing. It publishes the module root the same way as the other pure
## Python modules in this catalog.

import repro_project_dsl

const
  CythonVersion* = "3.3.2"
  CythonSourceUrl* =
    "https://files.pythonhosted.org/packages/98/de/dff7f5fcfd06a947b16bbd66568e3e8f291cd9a17c35fd04b43b5a7ad3bf/cython-3.3.2.tar.gz"
  CythonSourceHash* =
    "e789d9fd939b74fb8c572fc2b689e3b14bd141ba95243693a546064c8179a1d3"
  CythonSourceRepository* = "https://github.com/cython/cython"

package pythonCythonSource:
  versions:
    "3.3.2":
      sourceRevision = CythonVersion
      sourceUrl = CythonSourceUrl
      sourceRepository = CythonSourceRepository

  fetch:
    url: CythonSourceUrl
    sha256: CythonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-cython`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/Cython $extracted/pyximport $extracted/cython.py $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-cython"
      shell "chmod +x $out/bin/python-cython"

  runtimeDeps:
    discard
