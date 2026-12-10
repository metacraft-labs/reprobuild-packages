## hack-font -- the Hack monospaced font family for source code.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its
## realization is the source recipe at `packages/source/hack-font`, which
## installs upstream's release fonts under `usr/share/fonts`. The same
## package is the nixpkgs attribute `hack-font`.

import repro_project_dsl

package `hack-font`:
  discard
