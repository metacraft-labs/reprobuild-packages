## python-mergedeep -- mergedeep, deep merging of nested Python mappings.
##
## The canonical identity of the Python module tree, so that profiles, recipes
## and data files name it the same way everywhere. It declares no
## release-archive arm: upstream publishes mergedeep only on PyPI, as a wheel
## and an sdist. The from-source realization is
## `packages/source/python-mergedeep`, whose `python-mergedeep` command prints
## the module root an application copies or puts on its path;
## `packages/source/mkdocs` uses it.

import repro_project_dsl

package `python-mergedeep`:
  discard
