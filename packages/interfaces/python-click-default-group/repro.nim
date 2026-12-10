## python-click-default-group -- click-default-group, the Click command group
## that runs a default subcommand when none is named.
##
## The canonical identity of the Python module, so that profiles, data files
## and recipes name it the same way everywhere. Upstream publishes a
## pure-Python wheel and no binary, so there is no archive arm. The
## from-source realization is `packages/source/python-click-default-group`,
## whose `python-click-default-group` command prints the module root to put
## on a Python path. Nixpkgs carries it as
## `python3Packages.click-default-group`.

import repro_project_dsl

package `python-click-default-group`:
  discard
