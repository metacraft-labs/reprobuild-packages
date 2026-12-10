## python-tabulate -- tabulate, the Python library that prints tabular data
## as plain-text, Markdown, HTML and other tables.
##
## The canonical identity of the Python module, so that profiles, data files
## and recipes name it the same way everywhere. Upstream publishes a
## pure-Python wheel and no binary, so there is no archive arm. The
## from-source realization is `packages/source/python-tabulate`, whose
## `python-tabulate` command prints the module root to put on a Python path.
## Nixpkgs carries it as `python3Packages.tabulate`, Spack as `py-tabulate`.

import repro_project_dsl

package `python-tabulate`:
  discard
