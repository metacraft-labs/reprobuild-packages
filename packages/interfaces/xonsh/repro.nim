## xonsh -- xonsh, the Python-powered shell.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## releases on the Python package index are the sdist and pure-Python wheels,
## one per CPython minor version because the generated parser tables differ.
## Its GitHub releases also attach a Linux x86_64 AppImage, which is not
## pinned: an AppImage starts by mounting its embedded file system through
## FUSE, or by extracting itself when told to, so the download alone is not a
## dependable command. This definition therefore declares no archive
## realization. The from-source realization is `packages/source/xonsh`, which
## installs the `xonsh` command with prompt_toolkit for its interactive prompt.

import repro_project_dsl

package xonsh:
  discard
