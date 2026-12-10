## inim -- INim, the interactive Nim shell: a REPL that compiles each input
## (inim-repl/INim).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: `packages/source/inim` builds it from
## source with the catalog's Nim fork, and a profile naming it is otherwise
## realized from the host (PATH) or reported missing. Nixpkgs packages no INim.

import repro_project_dsl

package inim:
  discard
