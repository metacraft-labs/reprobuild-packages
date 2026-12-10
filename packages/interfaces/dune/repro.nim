## dune -- dune, the OCaml build system.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## attaches no Linux binary to its releases, so this definition declares no
## archive realization. `packages/source/dune` builds it from source; any
## other host realizes it from PATH or reports it missing.

import repro_project_dsl

package dune:
  executable dune:
    discard
