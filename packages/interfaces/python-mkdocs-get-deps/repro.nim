## python-mkdocs-get-deps -- mkdocs-get-deps, which lists the PyPI packages an
## `mkdocs.yml` needs.
##
## The canonical identity of the Python module tree, so that profiles, recipes
## and data files name it the same way everywhere. It declares no
## release-archive arm: upstream publishes mkdocs-get-deps only on PyPI, as a
## wheel and an sdist. The from-source realization is
## `packages/source/python-mkdocs-get-deps`, whose `python-mkdocs-get-deps`
## command prints the module root an application copies or puts on its path;
## `packages/source/mkdocs` uses it for `mkdocs get-deps`.

import repro_project_dsl

package `python-mkdocs-get-deps`:
  discard
