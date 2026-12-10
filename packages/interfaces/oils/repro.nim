## oils -- Oils, the OSH shell (bash-compatible) and the YSH shell.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, no Linux x86_64 binaries, so this
## definition declares no archive realization. The from-source realization
## is `packages/source/oils`, which builds the C++ release tarball and
## installs `oils-for-unix` with its `osh` and `ysh` links. Nixpkgs names the
## package `oils-for-unix`.

import repro_project_dsl

package oils:
  discard
