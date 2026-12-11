## moe -- moe, a vim-like terminal text editor written in Nim
## (fox0430/moe).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: `packages/source/moe` builds it from
## source with the catalog's Nim fork, and a profile naming it is otherwise
## realized from the host (PATH) or reported missing. It has no Nix
## realization: Nixpkgs packages no build of this editor, and its `moe`
## attribute is GNU moe, a different editor that shares the name, so
## `nixpkgs#moe` would realize the wrong program.

import repro_project_dsl

package moe:
  discard
