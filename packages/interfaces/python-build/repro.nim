## python-build -- build, pypa's PEP 517 build frontend (`python3 -m build`).
##
## build turns a Python source tree into a wheel or sdist through the backend
## its `pyproject.toml` names. Like the catalog's other Python modules, the
## package's one executable prints the module root a consumer puts on
## `PYTHONPATH`, together with those of `python-packaging` and
## `python-pyproject-hooks`; offline builds then run
## `python3 -m build --wheel --no-isolation --skip-dependency-check`.
##
## Realization: the from-source recipe `packages/source/python-build`. No
## archive arm: upstream publishes only the pure-Python sdist and wheel on
## PyPI, not a Linux binary.

import repro_project_dsl

package `python-build`:
  versions:
    "1.6.1":
      sourceRepository = "https://github.com/pypa/build"

  executable `python-build`:
    discard
