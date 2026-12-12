## python-docutils -- Docutils, the Python documentation utilities
## (`docutils`, `rst2html`, `rst2man` and the other reStructuredText front
## ends, and the `docutils` Python package).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## recipe, `packages/source/python-docutils`, builds upstream's PyPI release.
## This definition declares no archive realization: upstream publishes no
## Linux x86_64 binary, only a pure Python sdist and wheel. nixpkgs names the
## package `python3Packages.docutils`.

import repro_project_dsl

package `python-docutils`:
  discard
