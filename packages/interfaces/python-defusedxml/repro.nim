## python-defusedxml -- defusedxml, the hardened front end to Python's
## standard-library XML parsers.
##
## defusedxml refuses the entity-expansion, external-entity and DTD-retrieval
## tricks the standard parsers accept, so untrusted XML can be parsed safely.
## HTTPie pretty-prints XML responses through `defusedxml.minidom`. Like the
## catalog's other Python modules, the package's one executable prints the
## module root a consumer puts on `PYTHONPATH`.
##
## Realization: the from-source recipe `packages/source/python-defusedxml`.
## No archive arm: upstream publishes only the pure-Python sdist and wheel on
## PyPI, not a Linux binary.

import repro_project_dsl

package `python-defusedxml`:
  versions:
    "0.7.1":
      sourceRepository = "https://github.com/tiran/defusedxml"

  executable `python-defusedxml`:
    discard
