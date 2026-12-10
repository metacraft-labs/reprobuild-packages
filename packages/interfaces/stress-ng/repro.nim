## stress-ng -- stress-ng, the stress tester that loads the CPU, memory, file
## systems and kernel interfaces of a machine through hundreds of stressors.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares no
## provisioning arm: upstream publishes no Linux binary to pin, and no Nix
## contribution maps it yet (the nixpkgs attribute is `stress-ng`). The source
## recipe `packages/source/stress-ng` builds the `stress-ng` command from
## upstream's release.

import repro_project_dsl

package `stress-ng`:
  discard
