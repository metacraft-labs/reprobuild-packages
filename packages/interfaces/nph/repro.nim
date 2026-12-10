## nph -- the opinionated Nim code formatter (arnetheduck/nph).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## release archives are not pinned here yet, so this definition declares no
## archive realization; `packages/source/nph` builds it from source.
## Nixpkgs carries it as the attribute `nph`.

import repro_project_dsl

package nph:
  discard
