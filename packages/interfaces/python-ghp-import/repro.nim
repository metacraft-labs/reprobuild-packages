## python-ghp-import -- ghp-import, which commits a directory to a Git branch
## such as `gh-pages`.
##
## The canonical identity of the Python module tree, so that profiles, recipes
## and data files name it the same way everywhere. It declares no
## release-archive arm: upstream publishes ghp-import only on PyPI, as a wheel
## and an sdist. The from-source realization is
## `packages/source/python-ghp-import`, whose `python-ghp-import` command
## prints the module root an application copies or puts on its path;
## `packages/source/mkdocs` uses it for `mkdocs gh-deploy`.

import repro_project_dsl

package `python-ghp-import`:
  discard
