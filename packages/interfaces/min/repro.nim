## min -- min, a functional, concatenative programming language and shell
## (h3rald/min, now on sourcehut).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: `packages/source/min` builds it from
## source with the catalog's Nim fork, and a profile naming it is otherwise
## realized from the host (PATH) or reported missing. Nixpkgs removed its
## `min` package in October 2026, as it depends on PCRE1, so there is no Nix
## arm.

import repro_project_dsl

package min:
  discard
