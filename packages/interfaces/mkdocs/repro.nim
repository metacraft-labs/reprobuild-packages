## mkdocs -- MkDocs, the static site generator for project documentation.
##
## The canonical identity of the package, so that profiles, recipes and data
## files name it the same way everywhere. It declares no release-archive arm:
## upstream publishes MkDocs only as a Python wheel and an sdist on PyPI, not
## as a Linux x86_64 program. The from-source realization is
## `packages/source/mkdocs`, which assembles MkDocs and every module it imports
## from their PyPI sdists and runs them on the catalog's `python3`.

import repro_project_dsl

package mkdocs:
  discard
