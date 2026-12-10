## python-pluggy -- pluggy, the plugin and hook-calling framework behind
## pytest.
##
## The canonical identity of the Python module, so that profiles, data files
## and recipes name it the same way everywhere. Upstream publishes a
## pure-Python wheel and no binary, so there is no archive arm. The
## from-source realization is `packages/source/python-pluggy`, whose
## `python-pluggy` command prints the module root to put on a Python path.
## Nixpkgs carries it as `python3Packages.pluggy`, Spack as `py-pluggy`.

import repro_project_dsl

package `python-pluggy`:
  discard
