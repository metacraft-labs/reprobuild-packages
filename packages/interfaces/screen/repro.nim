## screen -- GNU Screen, the terminal multiplexer, also used to attach serial
## consoles.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt Linux binaries, so this definition declares no
## archive realization; the from-source recipe `packages/source/screen` builds
## it, and the Nix contribution catalog (reprobuild-nix-packages) can map
## the nixpkgs attribute `screen` to this name.

import repro_project_dsl

package screen:
  discard
