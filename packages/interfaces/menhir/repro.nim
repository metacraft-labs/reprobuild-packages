## menhir -- Menhir, the LR(1) parser generator for OCaml.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source archives only, so this definition declares no archive
## realization. `packages/source/menhir` builds it from source; any other
## host realizes it from PATH or reports it missing.

import repro_project_dsl

package menhir:
  executable menhir:
    discard
