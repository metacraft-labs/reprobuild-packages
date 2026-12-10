## dmidecode -- dmidecode, the DMI (SMBIOS) table decoder.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/dmidecode` builds it from source; upstream publishes no Linux
## binary archive, so this definition declares no archive realization. The
## Nix contribution catalog (reprobuild-nix-packages) can map the nixpkgs
## attribute `dmidecode` to this name.

import repro_project_dsl

package dmidecode:
  discard
