## lshw -- lshw, the hardware lister.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/lshw` builds it from source; upstream publishes no Linux
## binary archive, so this definition declares no archive realization. The
## Nix contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `lshw` to this name.

import repro_project_dsl

package lshw:
  discard
