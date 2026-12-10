## ocamlfind -- findlib, the OCaml library manager, and its `ocamlfind`
## command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs only, so this definition declares no archive
## realization. `packages/source/ocamlfind` builds it from source; any other
## host realizes it from PATH or reports it missing.

import repro_project_dsl

package ocamlfind:
  executable ocamlfind:
    discard
