## hdparm -- hdparm, the SATA/IDE disk parameter tool.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/hdparm` builds it from source; upstream publishes no Linux
## binary archive, so this definition declares no archive realization. The
## Nix contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `hdparm` to this name.

import repro_project_dsl

package hdparm:
  discard
