## python-libtmux -- libtmux, the typed Python API over tmux
## (tmux-python/libtmux).
##
## The canonical identity of the module, so that profiles, data files and
## recipes name it the same way everywhere. Its realization is the source
## recipe `packages/source/python-libtmux`, which, like the catalog's other
## Python modules, publishes the module root through a `python-libtmux`
## command that a consumer's build copies or puts on `PYTHONPATH` (`tmuxp`
## does).
##
## It has no Nix realization: nixpkgs' `python3Packages.libtmux` is a
## site-packages tree inside a Python environment and has no such command,
## so it would not be the same package to a consumer. Upstream publishes no
## binary archive (only the PyPI sdist and a pure-Python wheel).

import repro_project_dsl

package `python-libtmux`:
  discard
