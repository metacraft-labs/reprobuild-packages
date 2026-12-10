## xonsh -- xonsh, the Python-powered shell.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## releases on the Python package index are the sdist and pure-Python wheels,
## one per CPython minor version because the generated parser tables differ,
## so this definition declares no archive realization. The from-source
## realization is `packages/source/xonsh`, which installs the `xonsh` command
## with prompt_toolkit for its interactive prompt.

import repro_project_dsl

package xonsh:
  discard
