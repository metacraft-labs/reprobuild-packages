## python-multidict -- multidict, the aio-libs multi-value mapping for Python.
##
## multidict provides `MultiDict` and the case-insensitive `CIMultiDict`, the
## mappings HTTP headers and query strings need because a key may repeat.
## HTTPie keeps request headers in a `CIMultiDict`. Like the catalog's other
## Python modules, the package's one executable prints the module root a
## consumer puts on `PYTHONPATH`.
##
## Realization: the from-source recipe `packages/source/python-multidict`,
## which builds upstream's pure-Python implementation (no C accelerator).
## No archive arm: upstream publishes the sdist and wheels on PyPI only, not a
## Linux binary distribution.

import repro_project_dsl

package `python-multidict`:
  versions:
    "7.2.1":
      sourceRepository = "https://github.com/aio-libs/multidict"

  executable `python-multidict`:
    discard
