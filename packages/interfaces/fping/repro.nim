## fping -- fping, which sends ICMP echo requests to many hosts at once and
## reports which answer, with per-host round-trip statistics.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/fping` builds
## it, and the nixpkgs attribute of the same name is `fping`. Upstream
## publishes source releases only, so no Linux binary archive is pinned.

import repro_project_dsl

package fping:
  discard
