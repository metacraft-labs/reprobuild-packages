## python-cython -- Cython, the compiler from Python-like `.pyx` modules to C
## extension modules.
##
## A build-time tool for Python packages with C extensions. Like the
## catalog's other Python modules, the package's one executable prints the
## module root a consumer puts on `PYTHONPATH`; the compiler then runs as
## `python3 -m cython`.
##
## Realization: the from-source recipe `packages/source/python-cython`. No
## archive arm: upstream's PyPI wheels are per-Python-ABI extension builds
## or a pure-Python wheel, not a standalone Linux binary.

import repro_project_dsl

package `python-cython`:
  versions:
    "3.3.2":
      sourceRepository = "https://github.com/cython/cython"

  executable `python-cython`:
    discard
