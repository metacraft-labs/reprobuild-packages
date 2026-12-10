## ttop -- ttop, a terminal system monitor that keeps a history of its samples
## (inv2004/ttop).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: `packages/source/ttop` builds it from
## source with the catalog's Nim fork, and a profile naming it is otherwise
## realized from the host (PATH) or reported missing. The nixpkgs attribute
## of the same name packages the same program.

import repro_project_dsl

package ttop:
  discard
