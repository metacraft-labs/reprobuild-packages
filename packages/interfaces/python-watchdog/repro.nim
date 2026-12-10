## python-watchdog -- watchdog, the Python library for watching filesystem
## events.
##
## The canonical identity of the Python module tree, so that profiles, recipes
## and data files name it the same way everywhere. It declares no
## release-archive arm: upstream publishes watchdog only on PyPI, as wheels and
## an sdist, not as a Linux x86_64 program. The from-source realization is
## `packages/source/python-watchdog`, whose `python-watchdog` command prints
## the module root an application copies or puts on its path;
## `packages/source/mkdocs` uses it for `mkdocs serve`.

import repro_project_dsl

package `python-watchdog`:
  discard
