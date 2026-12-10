## python-flit-core -- flit_core, the PEP 517 build backend of the pypa/flit
## project.
##
## flit_core builds wheels and sdists for pure-Python projects and needs no
## other packaging tool, so it is the root of this catalog's PEP 517 chain:
## `python-installer`, `python-pyproject-hooks` and `python-build` are built
## with it. Like the catalog's other Python modules, the package's one
## executable prints the module root a consumer puts on `PYTHONPATH`.
##
## Realization: the from-source recipe `packages/source/python-flit-core`.
## No archive arm: upstream publishes only the pure-Python sdist and wheel on
## PyPI, not a Linux binary.

import repro_project_dsl

package `python-flit-core`:
  versions:
    "4.2.0":
      sourceRepository = "https://github.com/pypa/flit"

  executable `python-flit-core`:
    discard
