## cmatrix -- the scrolling "Matrix" character rain for terminals.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only, no Linux x86_64 binaries, so this
## definition declares no archive realization; `packages/source/cmatrix`
## builds the `cmatrix` command from the upstream release.

import repro_project_dsl

package cmatrix:
  executable cmatrix:
    discard
