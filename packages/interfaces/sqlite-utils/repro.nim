## sqlite-utils -- sqlite-utils, the command-line tool and Python library for
## building and querying SQLite databases: it loads CSV, TSV and JSON into
## tables and runs SQL from the shell.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux binary, only a pure-Python wheel, so there is no
## archive arm. The from-source realization is `packages/source/sqlite-utils`:
## the PyPI release and its pure-Python dependencies, run by the catalog's
## `python3`. Nixpkgs carries it as the top-level attribute `sqlite-utils`
## (`python3Packages.toPythonApplication sqlite-utils`).

import repro_project_dsl

package `sqlite-utils`:
  discard
