## ioping -- ioping, which measures the latency of a disk or file system the
## way ping measures a network's.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares no
## provisioning arm: upstream publishes no Linux binary to pin, and no Nix
## contribution maps it yet (the nixpkgs attribute is `ioping`). The source
## recipe `packages/source/ioping` builds the `ioping` command from upstream's
## release.

import repro_project_dsl

package ioping:
  discard
