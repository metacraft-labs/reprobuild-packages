## moe -- moe, a vim-like terminal text editor written in Nim
## (fox0430/moe).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: `packages/source/moe` builds it from
## source with the catalog's Nim fork, and a profile naming it is otherwise
## realized from the host (PATH) or reported missing. Nixpkgs' `moe`
## attribute is GNU moe, a different editor: it is not a realization of this
## package.

import repro_project_dsl

package moe:
  discard
