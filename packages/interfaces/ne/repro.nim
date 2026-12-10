## ne -- ne, the nice editor (github.com/vigna/ne).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: upstream publishes no Linux binary. The
## from-source recipe `packages/source/ne` builds it; otherwise a profile
## naming it is realized from the host (PATH) or reported missing. Nixpkgs
## carries the same program as the attribute `ne`.

import repro_project_dsl

package ne:
  discard
